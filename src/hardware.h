#pragma once

#include "device.h"

#include <QJsonObject>
#include <QObject>
#include <QTimer>

class Settings;

// Battery, charge limit, backlight, LED, vibration, clock and power, found
// through standard Linux interfaces (sysfs, evdev). Anything a device does
// not have is simply skipped, and on a desktop nothing is touched.
class Hardware : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool kiosk READ kiosk CONSTANT)
    Q_PROPERTY(int capacity READ capacity NOTIFY batteryChanged)
    Q_PROPERTY(bool hasBattery READ hasBattery CONSTANT)
    Q_PROPERTY(bool charging READ charging NOTIFY batteryChanged)
    Q_PROPERTY(bool plugged READ plugged NOTIFY batteryChanged)
    Q_PROPERTY(bool chargePaused READ chargePaused NOTIFY batteryChanged)
    Q_PROPERTY(bool chargeControl READ chargeControl CONSTANT)
    Q_PROPERTY(double temperature READ temperature NOTIFY batteryChanged)
    Q_PROPERTY(QString model READ model CONSTANT)
    Q_PROPERTY(QString version READ version CONSTANT)

public:
    Hardware(const QString &dataDir, Settings *settings, const DeviceConfig &config,
             QObject *parent = nullptr);

    bool kiosk() const { return m_config.kiosk; }
    int capacity() const { return m_capacity; }
    bool hasBattery() const { return !m_battery.isEmpty() || !kiosk(); }
    bool charging() const { return m_status == "Charging" || m_status == "Full"; }
    bool plugged() const { return m_plugged; }
    bool chargePaused() const;
    bool chargeControl() const { return m_method != "none"; }
    double temperature() const { return m_temperature; }
    QString model() const { return m_model; }
    QString version() const;

    Q_INVOKABLE void setBrightness(int percent);
    Q_INVOKABLE void setLed(bool on);
    Q_INVOKABLE void vibrate(int ms);
    Q_INVOKABLE void setWifi(bool on);
    Q_INVOKABLE bool setDateTime(int year, int month, int day, int hour, int minute);
    Q_INVOKABLE void reboot();
    Q_INVOKABLE void powerOff();

    void restoreClock();   // at boot: wall clock = RTC + saved offset
    void shutdown();       // on exit: re-enable charging, save clock offset

signals:
    void batteryChanged();

private:
    void findDevices();
    void poll();
    void updateCharging();
    void setPaused(bool paused);
    void saveClock();
    void saveState();

    static QString read(const QString &path, const QString &fallback = {});
    static bool write(const QString &path, const QByteArray &value);

    QString m_dataDir;
    Settings *m_settings;
    DeviceConfig m_config;
    QJsonObject m_state;
    QString m_model;

    QString m_battery, m_charger, m_backlight, m_led;
    QString m_method = "none";   // threshold | behaviour | input_current_limit | none
    int m_maxBacklight = 0, m_maxLed = 0, m_lastBrightness = -1;
    int m_vibFd = -1, m_vibEffect = -1, m_vibLength = 0;

    int m_capacity = 0;
    QString m_status;
    bool m_plugged = false;
    double m_temperature = 0;
    bool m_paused = false;
    int m_normalLimit = 500000;

    QTimer m_pollTimer, m_chargeTimer, m_clockTimer;
};
