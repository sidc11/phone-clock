#pragma once

#include "device.h"

#include <QObject>
#include <QTimer>
#include <QVector>
#include <functional>
#include <memory>

class QProcess;

// Fills `dst` with up to `max` mono samples; returns how many were written.
// Returning 0 ends playback.
using AudioSource = std::function<qsizetype(qint16 *dst, qsizetype max)>;

// Streams PCM samples to `aplay`, applying the volume in software. This
// works on any ALSA device: no mixer names are needed to fade sound in/out.
class AudioOut : public QObject
{
    Q_OBJECT

public:
    explicit AudioOut(const DeviceConfig &config, QObject *parent = nullptr);
    ~AudioOut() override;

    void play(AudioSource source, int rate, double volume);
    void play(const QVector<qint16> &samples, bool loop, double volume);   // 44.1 kHz
    void setVolume(double volume);   // 0 ... 1
    void stop();

private:
    void prepare();
    void feed();
    QString detectPcm();

    DeviceConfig m_config;
    QString m_pcm;
    bool m_prepared = false;
    QProcess *m_proc = nullptr;
    QTimer m_feeder;
    AudioSource m_source;
    int m_rate = 44100;
    double m_gain = 1;
};
