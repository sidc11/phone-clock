#include "sounds.h"

#include <QHash>
#include <QVariantMap>
#include <algorithm>
#include <cmath>
#include <utility>
#include <vector>

namespace {

constexpr int kRate = 44100;


using Partials = std::vector<std::pair<double, double>>;  // (frequency multiple, amplitude)

struct Tone
{
    const char *id;
    const char *name;
};

const Tone kTones[] = {
    {"chime", "Chime"},
    {"marimba", "Marimba"},
    {"bell", "Bell"},
    {"digital", "Digital"},
    {"beep", "Beep"},
};

void note(std::vector<float> &buf, double start, double length, double freq, double amp,
          double decay, const Partials &partials)
{
    const size_t s0 = size_t(start * kRate);
    const size_t n = size_t(length * kRate);
    if (buf.size() < s0 + n)
        buf.resize(s0 + n, 0.f);
    for (size_t i = 0; i < n; ++i) {
        const double t = double(i) / kRate;
        double env = std::exp(-decay * t) * std::min(1.0, t / 0.004);  // 4 ms attack
        env *= std::clamp((length - t) / 0.02, 0.0, 1.0);               // 20 ms release
        double v = 0;
        for (const auto &[mult, a] : partials)
            v += a * std::sin(2 * M_PI * freq * mult * t);
        buf[s0 + i] += float(amp * env * v);
    }
}

std::vector<float> synth(const QString &id)
{
    std::vector<float> b;
    if (id == "chime") {
        const Partials p{{1, 1}, {2, 0.35}, {3, 0.12}};
        const double notes[] = {659.25, 783.99, 1046.5, 1318.5};  // E5 G5 C6 E6
        for (int i = 0; i < 4; ++i)
            note(b, i * 0.18, 1.3, notes[i], 0.5, 3.2, p);
        b.resize(size_t(2.6 * kRate), 0.f);
    } else if (id == "marimba") {
        const Partials p{{1, 1}, {4, 0.22}, {9.8, 0.05}};
        const double notes[] = {523.25, 659.25, 783.99, 659.25, 523.25};  // C5 E5 G5 E5 C5
        const double at[] = {0, 0.28, 0.56, 0.84, 1.4};
        for (int i = 0; i < 5; ++i)
            note(b, at[i], 0.9, notes[i], 0.6, 6.5, p);
        b.resize(size_t(2.6 * kRate), 0.f);
    } else if (id == "bell") {
        const Partials p{{1, 1}, {2, 0.55}, {2.76, 0.4}, {5.4, 0.22}, {8.93, 0.08}};
        note(b, 0, 2.4, 659.25, 0.6, 1.4, p);
        b.resize(size_t(2.6 * kRate), 0.f);
    } else if (id == "digital") {
        const Partials p{{1, 1}, {3, 0.3}, {5, 0.15}};
        for (int g = 0; g < 2; ++g)
            for (int i = 0; i < 4; ++i)
                note(b, g * 0.7 + i * 0.12, 0.07, 2093.0, 0.5, 0, p);
        b.resize(size_t(1.8 * kRate), 0.f);
    } else {  // beep
        for (int i = 0; i < 4; ++i)
            note(b, i * 0.2, 0.12, 1760.0, 0.7, 0, {{1, 1}});
        b.resize(size_t(1.6 * kRate), 0.f);
    }
    float peak = 0.f;
    for (float v : b)
        peak = std::max(peak, std::abs(v));
    if (peak > 0)
        for (float &v : b)
            v *= 0.85f / peak;
    return b;
}

}  // namespace

QVariantList Sounds::list()
{
    QVariantList out;
    for (const Tone &t : kTones)
        out.append(QVariantMap{{"value", t.id}, {"text", t.name}});
    return out;
}

QString Sounds::name(const QString &id)
{
    for (const Tone &t : kTones)
        if (id == t.id)
            return t.name;
    return kTones[0].name;
}

const QVector<qint16> &Sounds::samples(const QString &id)
{
    static QHash<QString, QVector<qint16>> cache;
    QString tone = kTones[0].id;
    for (const Tone &t : kTones)
        if (id == t.id)
            tone = t.id;
    auto it = cache.find(tone);
    if (it == cache.end()) {
        const std::vector<float> f = synth(tone);
        QVector<qint16> pcm(qsizetype(f.size()));
        for (size_t i = 0; i < f.size(); ++i)
            pcm[qsizetype(i)] = qint16(std::lround(std::clamp(f[i], -1.f, 1.f) * 32767));
        it = cache.insert(tone, pcm);
    }
    return *it;
}
