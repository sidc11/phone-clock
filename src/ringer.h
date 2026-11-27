#pragma once

#include "audio.h"

#include <QDateTime>
#include <QObject>
#include <QTimer>
#include <QVariantList>

class AlarmModel;
class Hardware;
class Settings;

// Decides when alarms ring and drives the sound, LED and vibration.
class Ringer : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool active READ active NOTIFY activeChanged)
    Q_PROPERTY(QString label READ label NOTIFY activeChanged)
    Q_PROPERTY(bool snoozed READ snoozed NOTIFY snoozeChanged)
    Q_PROPERTY(QDateTime snoozeUntil READ snoozeUntil NOTIFY snoozeChanged)
    Q_PROPERTY(QVariantList sounds READ sounds CONSTANT)

public:
    Ringer(Settings *settings, AlarmModel *alarms, Hardware *hw, const DeviceConfig &config,
           QObject *parent = nullptr);

    bool active() const { return m_active; }
    QString label() const { return m_label; }
    bool snoozed() const { return m_snoozeUntil.isValid(); }
    QDateTime snoozeUntil() const { return m_snoozeUntil; }
    QVariantList sounds() const;

    void setSilent(bool silent) { m_silent = silent; }  // screenshots

    Q_INVOKABLE void test();
    Q_INVOKABLE void snooze();
    Q_INVOKABLE void dismiss();
    Q_INVOKABLE void cancelSnooze();
    Q_INVOKABLE void preview(const QString &sound);
    Q_INVOKABLE void stopPreview();
    Q_INVOKABLE QString soundName(const QString &id) const;

signals:
    void activeChanged();
    void snoozeChanged();

private:
    void check();
    void pulse();
    void start(const QString &label, const QString &sound, bool vibrate);
    QString resolveSound(const QString &sound) const;
    double volume() const;

    Settings *m_settings;
    AlarmModel *m_alarms;
    Hardware *m_hw;
    AudioOut m_audio;

    bool m_active = false;
    bool m_silent = false;
    QString m_label, m_sound;
    bool m_vibrate = true;
    qint64 m_startedMs = 0;
    int m_pulses = 0;
    QDateTime m_snoozeUntil;
    QTime m_lastMinute;

    QTimer m_checkTimer, m_pulseTimer;
};
