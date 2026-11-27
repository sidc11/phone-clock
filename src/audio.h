#pragma once

#include "device.h"

#include <QObject>
#include <QTimer>
#include <QVector>

class QProcess;

// Streams PCM samples to `aplay`, applying the volume in software. This
// works on any ALSA device: no mixer names are needed to fade the alarm in.
class AudioOut : public QObject
{
    Q_OBJECT

public:
    explicit AudioOut(const DeviceConfig &config, QObject *parent = nullptr);
    ~AudioOut() override;

    void play(const QVector<qint16> &samples, bool loop, double volume);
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
    QVector<qint16> m_samples;
    qsizetype m_pos = 0;
    bool m_loop = false;
    double m_gain = 1;
};
