#include "PitchShifter.h"

#include <atomic>

#include "signalsmith-stretch.h"

namespace {

/// Exposes an interleaved buffer as `buffer[channel][frame]`, the access pattern Stretch expects.
template<typename Sample>
struct Interleaved {
    struct Channel {
        Sample *data;
        int stride;
        Sample &operator[](int frame) const { return data[frame * stride]; }
    };

    Sample *data;
    int channels;
    Channel operator[](int channel) const { return {data + channel, channels}; }
};

}

struct HSPitchShifter {
    signalsmith::stretch::SignalsmithStretch<float> stretch;
    int channels;
    std::atomic<float> targetSemitones{0};
    float appliedSemitones = 0;
};

HSPitchShifter *HSPitchShifterCreate(int channels, float sampleRate) {
    auto *shifter = new HSPitchShifter();
    shifter->channels = channels;
    shifter->stretch.presetDefault(channels, sampleRate);
    return shifter;
}

void HSPitchShifterDestroy(HSPitchShifter *shifter) {
    delete shifter;
}

void HSPitchShifterSetSemitones(HSPitchShifter *shifter, float semitones) {
    shifter->targetSemitones.store(semitones, std::memory_order_relaxed);
}

int HSPitchShifterLatencySamples(const HSPitchShifter *shifter) {
    return shifter->stretch.inputLatency() + shifter->stretch.outputLatency();
}

void HSPitchShifterProcess(HSPitchShifter *shifter, const float *input, float *output, int frames) {
    float semitones = shifter->targetSemitones.load(std::memory_order_relaxed);
    if (semitones != shifter->appliedSemitones) {
        shifter->stretch.setTransposeSemitones(semitones);
        shifter->appliedSemitones = semitones;
    }
    shifter->stretch.process(
        Interleaved<const float>{input, shifter->channels}, frames,
        Interleaved<float>{output, shifter->channels}, frames
    );
}
