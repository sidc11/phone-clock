#include "audio.h"

#include <QDebug>
#include <QProcess>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QtGlobal>

AudioOut::AudioOut(const DeviceConfig &config, QObject *parent)
    : QObject(parent), m_config(config)
{
    m_feeder.setInterval(40);
    connect(&m_feeder, &QTimer::timeout, this, &AudioOut::feed);
}

AudioOut::~AudioOut()
{
    stop();
}

static QString run(const QString &program, const QStringList &args)
{
    QProcess p;
    p.start(program, args);
    if (!p.waitForFinished(5000))
        return {};
    return QString::fromLocal8Bit(p.readAllStandardOutput()).trimmed();
}

// Ask the ALSA use-case manager which PCM the loudspeaker is on.
QString AudioOut::detectPcm()
{
    if (!m_config.pcm.isEmpty())
        return m_config.pcm;
    const QString out = run("alsaucm", {"-c", m_config.ucmCard, "set", "_verb", m_config.ucmVerb,
                                        "get", "PlaybackPCM/" + m_config.ucmDevice});
    // Output looks like "  PlaybackPCM/Speaker=_ucm0001.hw:xiaomitissot,2"
    const int eq = out.lastIndexOf('=');
    QString pcm = eq >= 0 ? out.mid(eq + 1).trimmed() : QString();
    pcm.remove(QRegularExpression("^_ucm[0-9a-fA-F]+\\."));  // UCM-private prefix
    if (pcm.startsWith("hw:"))
        pcm.prepend("plug");   // let ALSA convert rate/channels
    return pcm.isEmpty() ? QStringLiteral("default") : pcm;
}

// Route audio to the loudspeaker (UCM) and raise device-specific mixers.
void AudioOut::prepare()
{
    if (m_prepared)
        return;
    m_prepared = true;
    if (!m_config.kiosk) {
        m_pcm = "default";
        return;
    }
    m_pcm = detectPcm();
    QProcess::execute("alsaucm", {"-c", m_config.ucmCard, "set", "_verb", m_config.ucmVerb,
                                  "set", "_enadev", m_config.ucmDevice});
    for (const QString &pair : m_config.mixerControls.split(';', Qt::SkipEmptyParts)) {
        const int eq = pair.lastIndexOf('=');
        if (eq > 0)
            QProcess::execute("amixer", {"-q", "-c", m_config.mixerCard, "cset",
                                         "name=" + pair.left(eq).trimmed(), pair.mid(eq + 1).trimmed()});
    }
    qInfo() << "audio output" << m_pcm;
}

void AudioOut::play(AudioSource source, int rate, double volume)
{
    stop();
    if (!source || QStandardPaths::findExecutable("aplay").isEmpty())
        return;
    prepare();
    m_source = std::move(source);
    m_rate = rate;
    setVolume(volume);
    m_proc = new QProcess(this);
    m_proc->start("aplay", {"-q", "-t", "raw", "-f", "S16_LE", "-r", QString::number(m_rate),
                            "-c", "1", "-D", m_pcm, "-"});
    feed();
    m_feeder.start();
}

void AudioOut::play(const QVector<qint16> &samples, bool loop, double volume)
{
    if (samples.isEmpty())
        return;
    auto pos = std::make_shared<qsizetype>(0);
    play([samples, loop, pos](qint16 *dst, qsizetype max) -> qsizetype {
        if (*pos >= samples.size()) {
            if (!loop)
                return 0;
            *pos = 0;
        }
        const qsizetype n = qMin(max, samples.size() - *pos);
        std::copy(samples.constData() + *pos, samples.constData() + *pos + n, dst);
        *pos += n;
        return n;
    }, 44100, volume);
}

void AudioOut::setVolume(double volume)
{
    const double v = qBound(0.0, volume, 1.0);
    m_gain = v * v;   // closer to how loud it sounds
}

// Keep about a quarter of a second queued, so volume changes apply quickly.
void AudioOut::feed()
{
    if (!m_proc || m_proc->state() == QProcess::NotRunning)
        return;
    const qsizetype chunk = m_rate / 20;   // 50 ms
    QVector<qint16> buf(chunk);
    while (m_proc->bytesToWrite() < m_rate / 4 * 2) {
        const qsizetype n = m_source(buf.data(), chunk);
        if (n <= 0) {
            m_proc->closeWriteChannel();
            m_feeder.stop();
            return;
        }
        for (qsizetype i = 0; i < n; ++i)
            buf[i] = qint16(buf[i] * m_gain);
        m_proc->write(reinterpret_cast<const char *>(buf.constData()), n * 2);
    }
}

void AudioOut::stop()
{
    m_feeder.stop();
    m_source = nullptr;
    if (m_proc) {
        QProcess *p = m_proc;
        m_proc = nullptr;
        p->kill();
        p->waitForFinished(500);
        p->deleteLater();
    }
}
