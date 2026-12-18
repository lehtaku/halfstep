#ifndef PitchShifter_h
#define PitchShifter_h

#ifdef __cplusplus
extern "C" {
#endif

/// Real-time pitch shifter for interleaved float32 audio, backed by Signalsmith Stretch.
typedef struct HSPitchShifter HSPitchShifter;

/// Allocates and configures the shifter. Not real-time safe.
HSPitchShifter *HSPitchShifterCreate(int channels, float sampleRate);

/// Not real-time safe; the shifter must no longer be in use by the audio thread.
void HSPitchShifterDestroy(HSPitchShifter *shifter);

/// Safe to call from any thread; applied at the start of the next process call.
void HSPitchShifterSetSemitones(HSPitchShifter *shifter, float semitones);

/// Total delay the shifter adds, in samples.
int HSPitchShifterLatencySamples(const HSPitchShifter *shifter);

/// Real-time safe. Input and output must not overlap.
void HSPitchShifterProcess(HSPitchShifter *shifter, const float *input, float *output, int frames);

#ifdef __cplusplus
}
#endif

#endif
