#include "ringer.h"
#include "alarmmodel.h"
#include "hardware.h"
#include "settings.h"
#include "sounds.h"

#include <QDebug>

Ringer::Ringer(Settings *settings, AlarmModel *alarms, Hardware *hw, const DeviceConfig &config,
               QObject *parent)
    : QObject(parent), m_settings(settings), m_alarms(alarms), m_hw(hw), m_audio(config)
{
    m_lastMinute = QTime(QTime::currentTime().hour(), QTime::currentTime().minute());
    connect(&m_checkTimer, &QTimer::timeout, this, &Ringer::check);
    m_checkTimer.start(1000);
    connect(&m_pulseTimer, &QTimer::timeout, this, &Ringer::pulse);
    m_pulseTimer.setInterval(500);
}

QVariantList Ringer::sounds() const
{
    return Sounds::list();
}

QString Ringer::soundName(const QString &id) const
{
    return Sounds::name(resolveSound(id));
}

QString Ringer::resolveSound(const QString &sound) const
{
    return sound.isEmpty() ? m_settings->text("default_sound") : sound;
}

double Ringer::volume() const
{
    return m_settings->integer("alarm_volume") / 100.0;
}

void Ringer::check()
{
    const QDateTime now = QDateTime::currentDateTime();
    const QTime minute(now.time().hour(), now.time().minute());
    if (minute != m_lastMinute) {
        m_lastMinute = minute;
        m_alarms->refreshNext();
        const QList<Alarm> due = m_alarms->due(now);
        for (const Alarm &a : due)
            if (a.days.isEmpty())
                m_alarms->setField(a.id, "enabled", false);  // one-time alarm
        if (!due.isEmpty() && !m_active) {
            cancelSnooze();
            start(due.first().label, due.first().sound, due.first().vibrate);
        }
    }
    if (m_snoozeUntil.isValid() && now >= m_snoozeUntil && !m_active) {
        m_snoozeUntil = {};
        emit snoozeChanged();
        start(m_label, m_sound, m_vibrate);
    }
}

void Ringer::start(const QString &label, const QString &sound, bool vibrate)
{
    qInfo() << "ringing:" << label;
    m_label = label;
    m_sound = sound;
    m_vibrate = vibrate;
    m_active = true;
    m_startedMs = QDateTime::currentMSecsSinceEpoch();
    m_pulses = 0;
    emit activeChanged();

    const bool gradual = m_settings->integer("gradual_volume") > 0;
    if (!m_silent)
        m_audio.play(Sounds::samples(resolveSound(sound)), true, gradual ? volume() * 0.25 : volume());
    m_pulseTimer.start();
    pulse();
}

// Twice a second: blink the LED, buzz every 2 s, fade the volume in.
void Ringer::pulse()
{
    if (!m_active)
        return;
    ++m_pulses;
    m_hw->setLed(m_pulses % 2 == 1);
    if (m_vibrate && m_pulses % 4 == 1)
        m_hw->vibrate(700);

    const double elapsed = (QDateTime::currentMSecsSinceEpoch() - m_startedMs) / 1000.0;
    const int ramp = m_settings->integer("gradual_volume");
    if (ramp > 0)
        m_audio.setVolume(volume() * (0.25 + 0.75 * qMin(1.0, elapsed / ramp)));
    if (elapsed > m_settings->integer("ring_minutes") * 60) {
        qInfo() << "silenced after" << int(elapsed) << "s";
        dismiss();
    }
}

void Ringer::test()
{
    start("", m_settings->text("default_sound"), true);
}

void Ringer::snooze()
{
    if (!m_active)
        return;
    dismiss();
    m_snoozeUntil = QDateTime::currentDateTime().addSecs(m_settings->integer("snooze_minutes") * 60);
    emit snoozeChanged();
}

void Ringer::dismiss()
{
    if (!m_active)
        return;
    m_active = false;
    m_pulseTimer.stop();
    m_audio.stop();
    m_hw->setLed(false);
    emit activeChanged();
}

void Ringer::cancelSnooze()
{
    if (m_snoozeUntil.isValid()) {
        m_snoozeUntil = {};
        emit snoozeChanged();
    }
}

void Ringer::preview(const QString &sound)
{
    if (!m_active && !m_silent)
        m_audio.play(Sounds::samples(sound), false, volume());
}

void Ringer::stopPreview()
{
    if (!m_active)
        m_audio.stop();
}
