#import <AVFoundation/AVFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreVideo/CoreVideo.h>
#import <CoreWLAN/CoreWLAN.h>
#import <dispatch/dispatch.h>
#import <Foundation/Foundation.h>
#import <IOBluetooth/IOBluetooth.h>
#import <IOKit/IOKitLib.h>
#import <Metal/Metal.h>
#import <VideoToolbox/VideoToolbox.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static NSString *const VendorID = @"vendor-id";
static NSString *const DeviceID = @"device-id";

static uint32_t readRegistryNumber(io_registry_entry_t entry, NSString *key) {
    id value = CFBridgingRelease(
        IORegistryEntryCreateCFProperty(entry, (__bridge CFStringRef)key, kCFAllocatorDefault, 0));
    if ([value isKindOfClass:[NSNumber class]]) {
        return [value unsignedIntValue];
    }
    if ([value isKindOfClass:[NSData class]] && [value length] >= 2) {
        const uint8_t *bytes = [value bytes];
        return bytes[0] | ((uint32_t)bytes[1] << 8);
    }
    return UINT32_MAX;
}

static uint32_t hexValue(id value) {
    if (![value isKindOfClass:[NSString class]] || [value length] != 4) {
        return UINT32_MAX;
    }
    const char *digits = [value UTF8String];
    if (strspn(digits, "0123456789ABCDEFabcdef") != 4) {
        return UINT32_MAX;
    }
    return (uint32_t)strtoul(digits, NULL, 16);
}

static uint64_t findHardware(NSDictionary *spec, BOOL usb) {
    uint32_t expectedVendor = hexValue(spec[@"vendor"]);
    uint32_t expectedDevice = hexValue(spec[@"device"]);
    if (expectedVendor == UINT32_MAX || expectedDevice == UINT32_MAX) {
        return 0;
    }
    io_iterator_t iterator = IO_OBJECT_NULL;
    kern_return_t status = IOServiceGetMatchingServices(kIOMainPortDefault,
        IOServiceMatching(usb ? "IOUSBHostDevice" : "IOPCIDevice"), &iterator);
    if (status != KERN_SUCCESS) {
        return 0;
    }

    unsigned matches = 0;
    uint64_t foundID = 0;
    io_registry_entry_t entry;
    while ((entry = IOIteratorNext(iterator))) {
        BOOL matchesIDs = readRegistryNumber(entry, usb ? @"idVendor" : VendorID) == expectedVendor &&
            readRegistryNumber(entry, usb ? @"idProduct" : DeviceID) == expectedDevice;
        if (matchesIDs && spec[@"subsystemVendor"]) {
            matchesIDs = readRegistryNumber(entry, @"subsystem-vendor-id") == hexValue(spec[@"subsystemVendor"]) &&
                readRegistryNumber(entry, @"subsystem-id") == hexValue(spec[@"subsystemDevice"]);
        }
        if (matchesIDs && IORegistryEntryGetRegistryEntryID(entry, &foundID) == KERN_SUCCESS) {
            matches++;
        }
        IOObjectRelease(entry);
    }
    IOObjectRelease(iterator);
    return matches == 1 ? foundID : 0;
}

static BOOL belongsToHardware(uint64_t serviceID, uint64_t hardwareID) {
    if (!serviceID || !hardwareID) {
        return NO;
    }
    if (serviceID == hardwareID) {
        return YES;
    }
    io_registry_entry_t entry = IOServiceGetMatchingService(kIOMainPortDefault,
        IORegistryEntryIDMatching(serviceID));
    while (entry != IO_OBJECT_NULL) {
        uint64_t currentID = 0;
        if (IORegistryEntryGetRegistryEntryID(entry, &currentID) == KERN_SUCCESS && currentID == hardwareID) {
            IOObjectRelease(entry);
            return YES;
        }
        io_registry_entry_t parent = IO_OBJECT_NULL;
        kern_return_t status = IORegistryEntryGetParentEntry(entry, kIOServicePlane, &parent);
        IOObjectRelease(entry);
        entry = status == KERN_SUCCESS ? parent : IO_OBJECT_NULL;
    }
    return NO;
}

static void reportWiFi(uint64_t hardwareID) {
    io_iterator_t iterator = IO_OBJECT_NULL;
    if (hardwareID && IOServiceGetMatchingServices(kIOMainPortDefault,
        IOServiceMatching("IOEthernetInterface"), &iterator) == KERN_SUCCESS) {
        io_registry_entry_t entry;
        while ((entry = IOIteratorNext(iterator))) {
            uint64_t interfaceID = 0;
            IORegistryEntryGetRegistryEntryID(entry, &interfaceID);
            NSString *name = CFBridgingRelease(
                IORegistryEntryCreateCFProperty(entry, CFSTR("BSD Name"), kCFAllocatorDefault, 0));
            IOObjectRelease(entry);
            if (name.length && belongsToHardware(interfaceID, hardwareID)) {
                CWInterface *wifi = [[CWWiFiClient sharedWiFiClient] interfaceWithName:name];
                printf("Wi-Fi MT7921: interfaccia %s, CoreWLAN %s, TX %.0f Mb/s\n",
                    name.UTF8String, wifi ? ([wifi powerOn] ? "acceso" : "spento") : "assente",
                    [wifi transmitRate]);
                IOObjectRelease(iterator);
                return;
            }
        }
        IOObjectRelease(iterator);
    }
    puts("Wi-Fi MT7921: nessuna interfaccia attribuita al dispositivo PCI.");
}

static BOOL runMetal(id<MTLDevice> device) {
    static NSString *const source = @"#include <metal_stdlib>\n"
        "using namespace metal;\n"
        "kernel void prova(device uint *values [[buffer(0)]], uint i [[thread_position_in_grid]]) {\n"
        "    values[i] = i * 3 + 7;\n}\n";
    NSError *error = nil;
    id<MTLLibrary> library = [device newLibraryWithSource:source options:nil error:&error];
    id<MTLFunction> function = [library newFunctionWithName:@"prova"];
    id<MTLComputePipelineState> pipeline = function ?
        [device newComputePipelineStateWithFunction:function error:&error] : nil;
    if (!pipeline) {
        printf("Metal %s: errore compilatore/pipeline %ld\n", device.name.UTF8String, (long)error.code);
        return NO;
    }
    const NSUInteger count = 64;
    id<MTLBuffer> buffer = [device newBufferWithLength:count * sizeof(uint32_t)
        options:MTLResourceStorageModeShared];
    id<MTLCommandQueue> queue = [device newCommandQueue];
    id<MTLCommandBuffer> command = [queue commandBuffer];
    id<MTLComputeCommandEncoder> encoder = [command computeCommandEncoder];
    if (!buffer || !encoder) {
        return NO;
    }
    memset(buffer.contents, 0, count * sizeof(uint32_t));
    [encoder setComputePipelineState:pipeline];
    [encoder setBuffer:buffer offset:0 atIndex:0];
    [encoder dispatchThreadgroups:MTLSizeMake(count, 1, 1) threadsPerThreadgroup:MTLSizeMake(1, 1, 1)];
    [encoder endEncoding];
    dispatch_semaphore_t completion = dispatch_semaphore_create(0);
    [command addCompletedHandler:^(__unused id<MTLCommandBuffer> finished) {
        dispatch_semaphore_signal(completion);
    }];
    [command commit];
    if (dispatch_semaphore_wait(completion, dispatch_time(DISPATCH_TIME_NOW, 10 * NSEC_PER_SEC))) {
        puts("Metal: timeout in attesa del risultato.");
        return NO;
    }
    if (command.status != MTLCommandBufferStatusCompleted) {
        return NO;
    }
    const uint32_t *values = buffer.contents;
    for (uint32_t index = 0; index < count; index++) {
        if (values[index] != index * 3 + 7) {
            return NO;
        }
    }
    return YES;
}

typedef struct {
    atomic_uint frames;
    atomic_int error;
} VideoResult;

static void didEncode(void *context, void *frame, OSStatus status, VTEncodeInfoFlags flags,
                      CMSampleBufferRef sample) {
    (void)frame;
    (void)flags;
    VideoResult *result = context;
    if (status != noErr) {
        atomic_store(&result->error, status);
    } else if (sample && CMSampleBufferDataIsReady(sample) && CMSampleBufferGetTotalSampleSize(sample) > 0) {
        atomic_fetch_add(&result->frames, 1);
    }
}

static void didDecode(void *context, void *frame, OSStatus status, VTDecodeInfoFlags flags,
                      CVImageBufferRef image, CMTime pts, CMTime duration) {
    (void)frame;
    (void)flags;
    (void)pts;
    (void)duration;
    VideoResult *result = context;
    if (status != noErr) {
        atomic_store(&result->error, status);
    } else if (image && CVPixelBufferGetWidth(image) == 320 && CVPixelBufferGetHeight(image) == 180) {
        atomic_fetch_add(&result->frames, 1);
    }
}

static BOOL usesHardware(VTSessionRef session, CFStringRef key) {
    CFTypeRef value = NULL;
    OSStatus status = VTSessionCopyProperty(session, key, kCFAllocatorDefault, &value);
    BOOL hardware = status == noErr && value && CFEqual(value, kCFBooleanTrue);
    if (value) {
        CFRelease(value);
    }
    return hardware;
}

static void probeEncode(uint64_t gpuID, CMVideoCodecType codec, const char *label) {
    NSDictionary *attrs = @{(__bridge NSString *)kCVPixelBufferIOSurfacePropertiesKey : @{}};
    CVPixelBufferRef frame = NULL;
    CVReturn allocation = CVPixelBufferCreate(kCFAllocatorDefault, 320, 180,
        kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, (__bridge CFDictionaryRef)attrs, &frame);
    if (allocation != kCVReturnSuccess) {
        printf("VideoToolbox codifica %s: errore pixel buffer %d\n", label, (int)allocation);
        return;
    }
    CVReturn lock = CVPixelBufferLockBaseAddress(frame, 0);
    if (lock != kCVReturnSuccess) {
        printf("VideoToolbox codifica %s: errore accesso pixel buffer %d\n", label, (int)lock);
        CVPixelBufferRelease(frame);
        return;
    }
    for (size_t plane = 0; plane < CVPixelBufferGetPlaneCount(frame); plane++) {
        memset(CVPixelBufferGetBaseAddressOfPlane(frame, plane), plane == 0 ? 80 : 128,
            CVPixelBufferGetBytesPerRowOfPlane(frame, plane) * CVPixelBufferGetHeightOfPlane(frame, plane));
    }
    CVPixelBufferUnlockBaseAddress(frame, 0);

    NSDictionary *spec = @{
        (__bridge NSString *)kVTVideoEncoderSpecification_RequireHardwareAcceleratedVideoEncoder : @YES,
        (__bridge NSString *)kVTVideoEncoderSpecification_RequiredEncoderGPURegistryID : @(gpuID)
    };
    VideoResult result = {0};
    VTCompressionSessionRef session = NULL;
    OSStatus status = VTCompressionSessionCreate(kCFAllocatorDefault, 320, 180, codec,
        (__bridge CFDictionaryRef)spec, NULL, NULL, didEncode, &result, &session);
    BOOL hardware = NO;
    if (status == noErr) {
        status = VTCompressionSessionEncodeFrame(session, frame, kCMTimeZero, CMTimeMake(1, 30),
            NULL, NULL, NULL);
        if (status == noErr) {
            status = VTCompressionSessionCompleteFrames(session, kCMTimeInvalid);
        }
        hardware = usesHardware((VTSessionRef)session, kVTCompressionPropertyKey_UsingHardwareAcceleratedVideoEncoder);
        VTCompressionSessionInvalidate(session);
        CFRelease(session);
    }
    CVPixelBufferRelease(frame);
    unsigned frames = atomic_load(&result.frames);
    int callbackStatus = atomic_load(&result.error);
    printf("RTX VideoToolbox codifica %s: %s (hardware=%s, frame=%u, stato=%d, callback=%d)\n",
        label, status == noErr && callbackStatus == noErr && hardware && frames == 1 ? "OK" : "FALLITA",
        hardware ? "si" : "no", frames, (int)status, callbackStatus);
}

static void probeDecode(uint64_t gpuID, NSURL *url) {
    const char *label = url.lastPathComponent.UTF8String;
    if (![[NSFileManager defaultManager] fileExistsAtPath:url.path]) {
        printf("VideoToolbox decodifica %s: clip assente.\n", label);
        return;
    }
    AVURLAsset *asset = [AVURLAsset URLAssetWithURL:url options:nil];
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    AVAssetTrack *track = [asset tracksWithMediaType:AVMediaTypeVideo].firstObject;
#pragma clang diagnostic pop
    NSError *error = nil;
    AVAssetReader *reader = [AVAssetReader assetReaderWithAsset:asset error:&error];
    if (!track || !reader) {
        printf("VideoToolbox decodifica %s: traccia illeggibile (%ld).\n", label, (long)error.code);
        return;
    }
    AVAssetReaderTrackOutput *output = [AVAssetReaderTrackOutput assetReaderTrackOutputWithTrack:track outputSettings:nil];
    if (![reader canAddOutput:output]) {
        printf("VideoToolbox decodifica %s: traccia compressa non esposta.\n", label);
        return;
    }
    [reader addOutput:output];
    if (![reader startReading]) {
        printf("VideoToolbox decodifica %s: lettura fallita (%ld).\n", label, (long)reader.error.code);
        return;
    }
    NSDictionary *spec = @{
        (__bridge NSString *)kVTVideoDecoderSpecification_RequireHardwareAcceleratedVideoDecoder : @YES,
        (__bridge NSString *)kVTVideoDecoderSpecification_RequiredDecoderGPURegistryID : @(gpuID)
    };
    VideoResult result = {0};
    VTDecompressionOutputCallbackRecord callback = {didDecode, &result};
    VTDecompressionSessionRef session = NULL;
    OSStatus status = noErr;
    CMSampleBufferRef sample;
    while ((sample = [output copyNextSampleBuffer])) {
        if (!session) {
            status = VTDecompressionSessionCreate(kCFAllocatorDefault, CMSampleBufferGetFormatDescription(sample),
                (__bridge CFDictionaryRef)spec, NULL, &callback, &session);
        }
        if (status == noErr) {
            status = VTDecompressionSessionDecodeFrame(session, sample, 0, NULL, NULL);
        }
        CFRelease(sample);
        if (status != noErr) {
            [reader cancelReading];
            break;
        }
    }
    BOOL hardware = NO;
    if (session) {
        OSStatus flush = VTDecompressionSessionFinishDelayedFrames(session);
        OSStatus wait = VTDecompressionSessionWaitForAsynchronousFrames(session);
        if (status == noErr) {
            status = flush == noErr ? wait : flush;
        }
        hardware = usesHardware((VTSessionRef)session, kVTDecompressionPropertyKey_UsingHardwareAcceleratedVideoDecoder);
        VTDecompressionSessionInvalidate(session);
        CFRelease(session);
    }
    unsigned frames = atomic_load(&result.frames);
    int callbackStatus = atomic_load(&result.error);
    printf("RTX VideoToolbox decodifica %s: %s (hardware=%s, frame=%u/12, stato=%d, callback=%d)\n",
        label, status == noErr && callbackStatus == noErr && hardware && frames == 12 &&
            reader.status == AVAssetReaderStatusCompleted ? "OK" : "FALLITA",
        hardware ? "si" : "no", frames, (int)status, callbackStatus);
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc != 3) {
            fputs("Uso: prova-tahoe profilo.json cartella-clip\n", stderr);
            return 2;
        }
        setvbuf(stdout, NULL, _IOLBF, 0);
        NSData *profileData = [NSData dataWithContentsOfFile:@(argv[1])];
        id profile = profileData ? [NSJSONSerialization JSONObjectWithData:profileData options:0 error:NULL] : nil;
        if (![profile isKindOfClass:[NSDictionary class]]) {
            fputs("Profilo hardware illeggibile.\n", stderr);
            return 2;
        }
        NSArray<NSString *> *hardwareKeys = @[@"gpuNvidia", @"gpuIntel", @"wifi", @"bluetooth", @"ethernet"];
        for (NSString *key in hardwareKeys) {
            id spec = profile[key];
            if (![spec isKindOfClass:[NSDictionary class]] ||
                ![spec[@"nome"] isKindOfClass:[NSString class]] ||
                hexValue(spec[@"vendor"]) == UINT32_MAX || hexValue(spec[@"device"]) == UINT32_MAX) {
                fprintf(stderr, "Voce hardware non valida: %s\n", key.UTF8String);
                return 2;
            }
        }
        printf("macOS %s\n", NSProcessInfo.processInfo.operatingSystemVersionString.UTF8String);
        NSDictionary *deviceIDs = @{
            @"gpuNvidia" : @(findHardware(profile[@"gpuNvidia"], NO)),
            @"gpuIntel" : @(findHardware(profile[@"gpuIntel"], NO)),
            @"wifi" : @(findHardware(profile[@"wifi"], NO)),
            @"bluetooth" : @(findHardware(profile[@"bluetooth"], YES)),
            @"ethernet" : @(findHardware(profile[@"ethernet"], NO))
        };
        for (NSString *key in hardwareKeys) {
            printf("%s %s:%s: %s\n", [profile[key][@"nome"] UTF8String], [profile[key][@"vendor"] UTF8String],
                [profile[key][@"device"] UTF8String], [deviceIDs[key] unsignedLongLongValue] ?
                    "enumerato" : "identificazione assente o ambigua");
        }
        reportWiFi([deviceIDs[@"wifi"] unsignedLongLongValue]);
        printf("Bluetooth: controller di sistema %s. Da verificare associazione al modulo interno e pairing.\n",
            [IOBluetoothHostController defaultController] ? "presente" : "assente");

        uint64_t rtxID = [deviceIDs[@"gpuNvidia"] unsignedLongLongValue];
        uint64_t intelID = [deviceIDs[@"gpuIntel"] unsignedLongLongValue];
        CGDirectDisplayID displays[16];
        uint32_t displayCount = 0;
        if (CGGetActiveDisplayList(16, displays, &displayCount) == kCGErrorSuccess) {
            for (uint32_t index = 0; index < displayCount; index++) {
                CGDirectDisplayID display = displays[index];
                id<MTLDevice> device = CGDirectDisplayCopyCurrentMetalDevice(display);
                const char *name = device ? device.name.UTF8String : "Metal assente";
                printf("Display %s %zux%zu: %s\n", CGDisplayIsBuiltin(display) ? "interno" : "esterno",
                    CGDisplayPixelsWide(display), CGDisplayPixelsHigh(display), name);
            }
        }
        id<MTLDevice> rtx = nil;
        for (id<MTLDevice> device in MTLCopyAllDevices()) {
            if (belongsToHardware(device.registryID, rtxID)) {
                rtx = device;
            } else if (belongsToHardware(device.registryID, intelID)) {
                printf("Intel Metal: %s\n", runMetal(device) ? "OK" : "FALLITA");
            }
        }
        if (!rtx) {
            puts("RTX: nessun dispositivo Metal corrispondente. Prove RTX rinviate.");
            return 0;
        }
        printf("RTX Metal: %s\n", runMetal(rtx) ? "OK" : "FALLITA");
        probeEncode(rtx.registryID, kCMVideoCodecType_H264, "H.264");
        probeEncode(rtx.registryID, kCMVideoCodecType_HEVC, "HEVC");
        NSURL *clips = [NSURL fileURLWithPath:@(argv[2]) isDirectory:YES];
        for (NSString *name in @[@"h264.mp4", @"hevc.mp4", @"av1.mp4"]) {
            probeDecode(rtx.registryID, [clips URLByAppendingPathComponent:name]);
        }
    }
    return 0;
}
