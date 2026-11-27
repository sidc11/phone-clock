#include "hardware.h"
#include "settings.h"

#include <QDateTime>
#include <QDebug>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QProcess>
#include <QSaveFile>
#include <QStandardPaths>
#include <QtGlobal>

#include <fcntl.h>
#include <linux/input.h>
#include <sys/ioctl.h>
#include <time.h>
#include <unistd.h>

static QStringList entries(const QString &dir, const QStringList &filters = {"*"})
{
    return QDir(dir).entryList(filters, QDir::Dirs | QDir::NoDotAndDotDot | QDir::System, QDir::Name);
}

Hardware::Hardware(const QString &dataDir, Settings *settings, const DeviceConfig &config, QObject *parent)
    : QObject(parent), m_dataDir(dataDir), m_settings(settings), m_config(config)
{
    QFile stateFile(QDir(dataDir).filePath("state.json"));
    if (stateFile.open(QIODevice::ReadOnly))
        m_state = QJsonDocument::fromJson(stateFile.readAll()).object();

    m_model = read("/proc/device-tree/model").remove(QChar('\0'));
    if (m_model.isEmpty())
        m_model = read("/sys/class/dmi/id/product_name");

    if (m_config.kiosk)
        findDevices();

    m_paused = m_state.value("charge_paused").toBool();
    m_normalLimit = m_state.value("charge_normal_limit").toInt(500000);
    if (m_paused && m_method != "threshold")
        setPaused(true);  // re-apply after a restart

    connect(&m_pollTimer, &QTimer::timeout, this, &Hardware::poll);
    m_pollTimer.start(10000);
    connect(&m_chargeTimer, &QTimer::timeout, this, &Hardware::updateCharging);
    m_chargeTimer.start(30000);
    connect(&m_clockTimer, &QTimer::timeout, this, [this] {
        saveClock();
        m_clockTimer.setInterval(600000);
    });
    m_clockTimer.start(60000);
    connect(settings, &Settings::changed, this, [this](const QString &key) {
        if (key.startsWith("charge"))
            updateCharging();
    });
    poll();
    updateCharging();
}

void Hardware::findDevices()
{
    // Power supplies: the battery and the external charger, by type.
    const QString ps = "/sys/class/power_supply/";
    for (const QString &name : entries(ps)) {
        const QString type = read(ps + name + "/type");
        const QString scope = read(ps + name + "/scope");
        if (type == "Battery" && scope != "Device" && m_battery.isEmpty())
            m_battery = ps + name;
        else if ((type == "USB" || type == "Mains") && m_charger.isEmpty())
            m_charger = ps + name;
    }

    // Charge control, most standard first. input_current_limit only when the
    // device profile asks for it: on some chargers 0 does not mean "off".
    auto writable = [](const QString &path) { return QFileInfo(path).isWritable(); };
    const QString wanted = m_config.chargeMethod;
    if ((wanted.isEmpty() || wanted == "threshold") && writable(m_battery + "/charge_control_end_threshold"))
        m_method = "threshold";
    else if ((wanted.isEmpty() || wanted == "behaviour") && writable(m_battery + "/charge_behaviour"))
        m_method = "behaviour";
    else if (wanted == "input_current_limit" && writable(m_charger + "/input_current_limit"))
        m_method = "input_current_limit";

    // Backlight: prefer the panel's own over a generic one.
    const QStringList bl = entries("/sys/class/backlight");
    if (!bl.isEmpty())
        m_backlight = "/sys/class/backlight/" + bl.first();
    m_maxBacklight = read(m_backlight + "/max_brightness", "0").toInt();

    // Notification LED: skip storage/keyboard activity LEDs.
    for (const QString &name : entries("/sys/class/leds")) {
        const QString n = name.toLower();
        if (n.contains("mmc") || n.contains("kbd") || n.contains("::") || n.contains("flash")
            || n.contains("torch") || n.contains("lcd") || n.contains("backlight"))
            continue;
        m_led = "/sys/class/leds/" + name;
        if (n.contains("indicator") || n.contains("status") || n.contains("white"))
            break;  // the best match
    }
    m_maxLed = read(m_led + "/max_brightness", "0").toInt();

    // Vibration: the first input device that supports force-feedback rumble.
    for (const QString &ev : entries("/sys/class/input", {"event*"})) {
        const QStringList words = read("/sys/class/input/" + ev + "/device/capabilities/ff")
                                      .split(' ', Qt::SkipEmptyParts);
        // FF_RUMBLE is bit 0x50 = 80: bit 16 of the second 64-bit word (words are printed highest first).
        bool rumble = false;
        if (!words.isEmpty()) {
            const int idx = int(words.size()) - 1 - 1;
            rumble = idx >= 0 && (words.at(idx).toULongLong(nullptr, 16) & (1ULL << 16));
        }
        if (rumble) {
            m_vibFd = ::open(QByteArray("/dev/input/" + ev.toLatin1()).constData(), O_RDWR | O_CLOEXEC);
            break;
        }
    }

    qInfo().noquote() << "device:" << m_model << "| battery" << m_battery << "| charger" << m_charger
                      << "| charge control" << m_method << "| backlight" << m_backlight
                      << "| led" << m_led << "| vibration" << (m_vibFd >= 0 ? "yes" : "no");
}

QString Hardware::version() const
{
    return QStringLiteral(APP_VERSION " · Qt ") + qVersion();
}

QString Hardware::read(const QString &path, const QString &fallback)
{
    QFile f(path);
    if (path.isEmpty() || path.startsWith('/') == false || !f.open(QIODevice::ReadOnly))
        return fallback;
    return QString::fromLatin1(f.readAll()).trimmed();
}

bool Hardware::write(const QString &path, const QByteArray &value)
{
    QFile f(path);
    if (path.isEmpty() || !f.open(QIODevice::WriteOnly)) {
        if (!path.isEmpty())
            qWarning() << "write failed" << path << f.errorString();
        return false;
    }
    return f.write(value) == value.size();
}

void Hardware::saveState()
{
    QSaveFile f(QDir(m_dataDir).filePath("state.json"));
    if (f.open(QIODevice::WriteOnly)) {
        f.write(QJsonDocument(m_state).toJson());
        f.commit();
    }
}

// ------------------------------------------------------------ battery ---

void Hardware::poll()
{
    if (!m_config.kiosk) {  // desktop: pretend
        m_capacity = 76;
        m_status = "Charging";
        m_plugged = true;
        m_temperature = 30;
    } else if (!m_battery.isEmpty()) {
        m_capacity = read(m_battery + "/capacity", "0").toInt();
        m_status = read(m_battery + "/status", "Unknown");
        m_temperature = read(m_battery + "/temp", "0").toDouble() / 10.0;
        m_plugged = m_charger.isEmpty() ? m_status != "Discharging"
                                        : read(m_charger + "/online", "0") == "1";
    }
    emit batteryChanged();
}

bool Hardware::chargePaused() const
{
    if (!m_plugged || m_method == "none")
        return false;
    if (m_method == "threshold")
        return m_settings->flag("charge_limit") && !charging();
    return m_paused;
}

void Hardware::setPaused(bool paused)
{
    bool ok = false;
    if (m_method == "behaviour") {
        ok = write(m_battery + "/charge_behaviour", paused ? "inhibit-charge" : "auto");
    } else if (m_method == "input_current_limit") {
        // On qcom-smbchg (Mi A1) a limit of 0 suspends charging. Reading it
        // back still shows the old value, so the state is tracked ourselves.
        const QString icl = m_charger + "/input_current_limit";
        if (paused) {
            const int current = read(icl, "0").toInt();
            if (current > 0)
                m_normalLimit = current;
            ok = write(icl, "0");
        } else {
            ok = write(icl, QByteArray::number(m_normalLimit));
        }
    }
    if (!ok)
        return;
    if (paused != m_paused)
        qInfo() << (paused ? "charging paused" : "charging resumed") << "at" << m_capacity << "%";
    m_paused = paused;
    m_state.insert("charge_paused", paused);
    m_state.insert("charge_normal_limit", m_normalLimit);
    saveState();
    emit batteryChanged();
}

void Hardware::updateCharging()
{
    if (m_method == "none")
        return;
    poll();
    const bool limit = m_settings->flag("charge_limit");
    const int stop = m_settings->integer("charge_stop");
    const int start = qMin(m_settings->integer("charge_start"), stop - 5);

    if (m_method == "threshold") {
        // The kernel keeps the battery in range by itself.
        const QByteArray end = QByteArray::number(limit ? stop : 100);
        const QByteArray begin = QByteArray::number(limit ? start : 0);
        write(m_battery + "/charge_control_start_threshold", "0");  // keep start < end while changing
        write(m_battery + "/charge_control_end_threshold", end);
        write(m_battery + "/charge_control_start_threshold", begin);
        return;
    }
    if (!limit) {
        if (m_paused)
            setPaused(false);
        return;
    }
    if (!m_paused && m_plugged && m_capacity >= stop)
        setPaused(true);
    else if (m_paused && m_capacity <= start)
        setPaused(false);
    else if (m_paused && m_status == "Charging")
        setPaused(true);  // charger re-plugged and the driver reset itself
}

// ---------------------------------------------------- screen and light ---

void Hardware::setBrightness(int percent)
{
    if (m_backlight.isEmpty() || percent == m_lastBrightness)
        return;
    m_lastBrightness = percent;
    // 0 turns the backlight off (sleep screen); anything else stays visible.
    const int value = percent <= 0 ? 0 : qMax(1, qRound(m_maxBacklight * percent / 100.0));
    write(m_backlight + "/brightness", QByteArray::number(value));
}

void Hardware::setLed(bool on)
{
    if (!m_led.isEmpty())
        write(m_led + "/brightness", QByteArray::number(on ? qMax(1, m_maxLed) : 0));
}

void Hardware::vibrate(int ms)
{
    if (m_vibFd < 0)
        return;
    if (ms != m_vibLength) {
        ff_effect effect{};
        effect.type = FF_RUMBLE;
        effect.id = static_cast<__s16>(m_vibEffect);
        effect.replay.length = static_cast<__u16>(ms);
        effect.u.rumble.strong_magnitude = 0xFFFF;
        effect.u.rumble.weak_magnitude = 0xFFFF;
        if (ioctl(m_vibFd, EVIOCSFF, &effect) < 0) {
            qWarning() << "vibration: upload failed";
            return;
        }
        m_vibEffect = effect.id;
        m_vibLength = ms;
    }
    input_event play{};
    play.type = EV_FF;
    play.code = static_cast<__u16>(m_vibEffect);
    play.value = 1;
    if (::write(m_vibFd, &play, sizeof play) < 0)
        qWarning() << "vibration: play failed";
}

// ---------------------------------------------------------------- clock ---

// Many phone RTCs (e.g. Qualcomm PMICs) can be read but not set from Linux,
// and count from an arbitrary point. So we save (wall time - rtc) and
// restore from it at boot. On devices whose RTC works normally the offset
// is simply ~0.
static qint64 rtcSeconds()
{
    QFile f("/sys/class/rtc/rtc0/since_epoch");
    if (!f.open(QIODevice::ReadOnly))
        return -1;
    bool ok = false;
    const qint64 v = f.readAll().trimmed().toLongLong(&ok);
    return ok ? v : -1;
}

static bool ntpSynced()
{
    QProcess p;
    p.start("timedatectl", {"show", "-p", "NTPSynchronized", "--value"});
    return p.waitForFinished(3000) && p.readAllStandardOutput().trimmed() == "yes";
}

static bool setSystemTime(qint64 secs)
{
    timespec ts{};
    ts.tv_sec = secs;
    return clock_settime(CLOCK_REALTIME, &ts) == 0;
}

void Hardware::saveClock()
{
    const qint64 rtc = rtcSeconds();
    if (rtc < 0 || !m_config.kiosk)
        return;
    m_state.insert("rtc_offset", QDateTime::currentSecsSinceEpoch() - rtc);
    saveState();
}

void Hardware::restoreClock()
{
    const qint64 rtc = rtcSeconds();
    double uptime = 0;
    QFile up("/proc/uptime");
    if (up.open(QIODevice::ReadOnly))
        uptime = up.readAll().split(' ').value(0).toDouble();
    // Only right after boot: a later restart must not undo a manual time set.
    if (!m_config.kiosk || rtc < 0 || !m_state.contains("rtc_offset") || uptime > 300 || ntpSynced())
        return;
    const qint64 target = rtc + qint64(m_state.value("rtc_offset").toDouble());
    if (qAbs(target - QDateTime::currentSecsSinceEpoch()) > 30 && setSystemTime(target))
        qInfo() << "clock restored from RTC:" << QDateTime::fromSecsSinceEpoch(target).toString();
}

bool Hardware::setDateTime(int year, int month, int day, int hour, int minute)
{
    const QDateTime when(QDate(year, month, day), QTime(hour, minute));
    if (!when.isValid() || !m_config.kiosk)
        return false;
    if (!setSystemTime(when.toSecsSinceEpoch())) {
        qWarning() << "could not set the clock";
        return false;
    }
    QProcess::execute("hwclock", {"-w"});  // works on devices with a settable RTC
    saveClock();
    qInfo() << "clock set by user:" << when.toString();
    return true;
}

// --------------------------------------------------------------- system ---

void Hardware::setWifi(bool on)
{
    if (m_config.kiosk && !QStandardPaths::findExecutable("nmcli").isEmpty())
        QProcess::startDetached("nmcli", {"radio", "wifi", on ? "on" : "off"});
}

void Hardware::shutdown()
{
    setLed(false);
    if (m_paused && m_method != "threshold") {
        const bool keep = m_paused;
        setPaused(false);         // never leave the phone unable to charge
        m_state.insert("charge_paused", keep);  // re-applied on next start if still needed
        saveState();
    }
    saveClock();
}

static void systemPower(const QString &action)
{
    if (!QStandardPaths::findExecutable("systemctl").isEmpty())
        QProcess::startDetached("systemctl", {action});
    else
        QProcess::startDetached(action, {});   // OpenRC / busybox: reboot, poweroff
}

void Hardware::reboot()
{
    shutdown();
    if (m_config.kiosk)
        systemPower("reboot");
}

void Hardware::powerOff()
{
    shutdown();
    if (m_config.kiosk)
        systemPower("poweroff");
}
