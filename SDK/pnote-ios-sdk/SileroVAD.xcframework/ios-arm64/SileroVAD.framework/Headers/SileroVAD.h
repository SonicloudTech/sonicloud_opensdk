#import <Foundation/Foundation.h>
#include <stdint.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT __attribute__((visibility("default"))) NSErrorDomain const SileroVADErrorDomain;

typedef NS_ERROR_ENUM(SileroVADErrorDomain, SileroVADErrorCode) {
    SileroVADErrorInvalidInput = 1,
    SileroVADErrorModelUnavailable,
    SileroVADErrorInferenceFailed,
    SileroVADErrorSessionEnded,
};

/// One session per contiguous recording. Submit PCM chunks in recording order.
__attribute__((visibility("default")))
@interface SileroVAD : NSObject

/// Creates a session using the bundled model. sampleRate must be 8000 or 16000 Hz.
- (nullable instancetype)initWithSampleRate:(NSInteger)sampleRate
                                      error:(NSError **)error;

- (nullable instancetype)initWithSampleRate:(NSInteger)sampleRate
                            speechThreshold:(float)speechThreshold
                                      error:(NSError **)error NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

/// Appends mono, signed 16-bit PCM. sampleCount is the number of samples.
- (BOOL)appendPCM16:(const int16_t *)samples
        sampleCount:(NSUInteger)sampleCount
              error:(NSError **)error;

/// Finalizes the input and returns alternating start and end timestamps in seconds.
/// An empty array indicates that no speech was detected.
- (nullable NSArray<NSNumber *> *)finishWithError:(NSError **)error;

/// Detects speech in one independent mono float PCM window. Reuse this instance for subsequent windows.
- (nullable NSArray<NSNumber *> *)detectFloatPCM:(const float *)samples
                                     sampleCount:(NSUInteger)sampleCount
                                           error:(NSError **)error;

@end

NS_ASSUME_NONNULL_END
