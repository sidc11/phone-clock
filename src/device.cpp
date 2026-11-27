#include "device.h"

#include <QDir>
#include <QFile>
#include <QSettings>
#include <QtGlobal>

DeviceConfig DeviceConfig::load()
{
    DeviceConfig c;
    // A desktop session has a display server; a phone running us as a
    // service draws straight to the screen (KMS) instead.
    c.kiosk = qEnvironmentVariableIsEmpty("WAYLAND_DISPLAY") && qEnvironmentVariableIsEmpty("DISPLAY")
              && !QDir("/dev/dri").entryList({"card*"}, QDir::System).isEmpty();

    QString path = qEnvironmentVariable("PHONE_CLOCK_DEVICE_CONF");
    if (path.isEmpty())
        path = "/etc/phone-clock/device.conf";
    if (!QFile::exists(path))
        return c;

    QSettings ini(path, QSettings::IniFormat);
    c.scale = ini.value("display/scale", 0).toDouble();
    c.pcm = ini.value("audio/pcm").toString();
    c.ucmCard = ini.value("audio/ucm_card", c.ucmCard).toString();
    c.ucmVerb = ini.value("audio/ucm_verb", c.ucmVerb).toString();
    c.ucmDevice = ini.value("audio/ucm_device", c.ucmDevice).toString();
    c.mixerCard = ini.value("audio/mixer_card", c.mixerCard).toString();
    c.mixerControls = ini.value("audio/mixer_controls").toString();
    c.chargeMethod = ini.value("charging/method").toString();
    return c;
}

double DeviceConfig::screenScale()
{
    // /sys/class/drm/card0-DSI-1/modes lists "1080x1920" first.
    const QDir drm("/sys/class/drm");
    for (const QString &name : drm.entryList({"card*-*"}, QDir::Dirs | QDir::System)) {
        QFile status(drm.filePath(name + "/status"));
        if (!status.open(QIODevice::ReadOnly) || status.readAll().trimmed() != "connected")
            continue;
        QFile modes(drm.filePath(name + "/modes"));
        if (!modes.open(QIODevice::ReadOnly))
            continue;
        const QList<QByteArray> wh = modes.readLine().trimmed().split('x');
        if (wh.size() != 2)
            continue;
        const int shortSide = qMin(wh[0].toInt(), wh[1].toInt());
        if (shortSide > 0)
            return qBound(1.0, shortSide / 411.0, 4.0);
    }
    return 0;
}
