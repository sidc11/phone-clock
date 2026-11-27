#include "settings.h"

#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>

static QVariantMap defaults()
{
    return {
        {"time_format", "24h"},          // "24h" | "12h"
        {"clock_style", "digital"},      // "digital" | "analog"
        {"show_seconds", false},
        {"theme", "dark"},               // "dark" | "light" | "auto"
        {"accent", "blue"},              // blue | orange | green | purple | pink
        {"text_size", "large"},          // normal | large | huge
        {"brightness_day", 60},          // percent
        {"night_dim", true},
        {"night_brightness", 5},         // percent
        {"night_hours", "22-7"},         // "start-end", 24h hours
        {"screensaver_after", 60},       // seconds, 0 = never
        {"alarm_volume", 80},            // percent
        {"gradual_volume", 30},          // seconds to reach full volume, 0 = off
        {"default_sound", "chime"},
        {"snooze_minutes", 5},
        {"ring_minutes", 10},            // auto-silence after this long
        {"charge_limit", true},
        {"charge_stop", 80},
        {"charge_start", 30},
        {"wifi", true},
    };
}

Settings::Settings(const QString &dataDir, QObject *parent)
    : QObject(parent), m_path(QDir(dataDir).filePath("settings.json")), m_values(defaults())
{
    QFile file(m_path);
    if (file.open(QIODevice::ReadOnly)) {
        const QVariantMap stored = QJsonDocument::fromJson(file.readAll()).object().toVariantMap();
        for (auto it = stored.cbegin(); it != stored.cend(); ++it)
            if (m_values.contains(it.key()))
                m_values.insert(it.key(), it.value());
    }
}

void Settings::set(const QString &key, const QVariant &value)
{
    if (m_values.value(key) == value)
        return;
    m_values.insert(key, value);
    save();
    emit valuesChanged();
    emit changed(key);
}

bool Settings::isNightHour(int hour) const
{
    const QStringList parts = text("night_hours").split('-');
    const int start = parts.value(0, "22").toInt();
    const int end = parts.value(1, "7").toInt();
    if (start == end)
        return false;
    if (start > end)
        return hour >= start || hour < end;
    return hour >= start && hour < end;
}

void Settings::save() const
{
    QSaveFile file(m_path);  // atomic: a power cut never leaves half a file
    if (file.open(QIODevice::WriteOnly)) {
        file.write(QJsonDocument(QJsonObject::fromVariantMap(m_values)).toJson());
        file.commit();
    }
}
