#include "alarmmodel.h"

#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>
#include <QUuid>
#include <algorithm>

AlarmModel::AlarmModel(const QString &dataDir, QObject *parent)
    : QAbstractListModel(parent), m_path(QDir(dataDir).filePath("alarms.json"))
{
    QFile file(m_path);
    if (file.open(QIODevice::ReadOnly)) {
        const QJsonArray list = QJsonDocument::fromJson(file.readAll()).array();
        for (const QJsonValue &v : list) {
            const QJsonObject o = v.toObject();
            Alarm a;
            a.id = o.value("id").toString(QUuid::createUuid().toString(QUuid::Id128).left(8));
            a.hour = o.value("hour").toInt(7);
            a.minute = o.value("minute").toInt();
            for (const QJsonValue &d : o.value("days").toArray())
                a.days.append(d.toInt());
            a.enabled = o.value("enabled").toBool(true);
            a.label = o.value("label").toString();
            a.sound = o.value("sound").toString();
            a.vibrate = o.value("vibrate").toBool(true);
            m_alarms.append(a);
        }
    }
    std::sort(m_alarms.begin(), m_alarms.end(), [](const Alarm &x, const Alarm &y) {
        return x.hour * 60 + x.minute < y.hour * 60 + y.minute;
    });
    refreshNext();
}

int AlarmModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : int(m_alarms.size());
}

QVariant AlarmModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() >= m_alarms.size())
        return {};
    const Alarm &a = m_alarms.at(index.row());
    switch (role) {
    case AlarmIdRole: return a.id;
    case HourRole: return a.hour;
    case MinuteRole: return a.minute;
    case DaysRole: {
        QVariantList days;
        for (int d : a.days)
            days.append(d);
        return days;
    }
    case IsOnRole: return a.enabled;
    case LabelRole: return a.label;
    case SoundRole: return a.sound;
    case VibrateRole: return a.vibrate;
    }
    return {};
}

QHash<int, QByteArray> AlarmModel::roleNames() const
{
    return {
        {AlarmIdRole, "alarmId"}, {HourRole, "hour"}, {MinuteRole, "minute"},
        {DaysRole, "days"}, {IsOnRole, "isOn"}, {LabelRole, "label"},
        {SoundRole, "sound"}, {VibrateRole, "vibrate"},
    };
}

QString AlarmModel::add(int hour, int minute)
{
    Alarm a;
    a.id = QUuid::createUuid().toString(QUuid::Id128).left(8);
    a.hour = hour;
    a.minute = minute;
    beginResetModel();
    m_alarms.append(a);
    sortAndSave();
    endResetModel();
    emit countChanged();
    refreshNext();
    return a.id;
}

void AlarmModel::setField(const QString &id, const QString &field, const QVariant &value)
{
    const int row = indexOf(id);
    if (row < 0)
        return;
    Alarm &a = m_alarms[row];
    if (field == "hour" || field == "minute") {
        (field == "hour" ? a.hour : a.minute) = value.toInt();
        beginResetModel();  // order may change
        sortAndSave();
        endResetModel();
    } else {
        if (field == "enabled")
            a.enabled = value.toBool();
        else if (field == "label")
            a.label = value.toString();
        else if (field == "sound")
            a.sound = value.toString();
        else if (field == "vibrate")
            a.vibrate = value.toBool();
        else if (field == "days") {
            a.days.clear();
            for (const QVariant &d : value.toList())
                a.days.append(d.toInt());
            std::sort(a.days.begin(), a.days.end());
        }
        sortAndSave();
        const QModelIndex idx = index(row);
        emit dataChanged(idx, idx);
    }
    refreshNext();
}

void AlarmModel::remove(const QString &id)
{
    const int row = indexOf(id);
    if (row < 0)
        return;
    beginRemoveRows({}, row, row);
    m_alarms.removeAt(row);
    endRemoveRows();
    sortAndSave();
    emit countChanged();
    refreshNext();
}

QString AlarmModel::firstId() const
{
    return m_alarms.isEmpty() ? QString() : m_alarms.first().id;
}

QList<Alarm> AlarmModel::due(const QDateTime &now) const
{
    const int weekday = now.date().dayOfWeek() - 1;
    QList<Alarm> result;
    for (const Alarm &a : m_alarms)
        if (a.enabled && a.hour == now.time().hour() && a.minute == now.time().minute()
            && (a.days.isEmpty() || a.days.contains(weekday)))
            result.append(a);
    return result;
}

QDateTime AlarmModel::nextTime(const Alarm &a, const QDateTime &now)
{
    for (int offset = 0; offset < 8; ++offset) {
        const QDate day = now.date().addDays(offset);
        const QDateTime when(day, QTime(a.hour, a.minute));
        if (when > now && (a.days.isEmpty() || a.days.contains(day.dayOfWeek() - 1)))
            return when;
    }
    return {};
}

void AlarmModel::refreshNext()
{
    const QDateTime now = QDateTime::currentDateTime();
    QDateTime best;
    for (const Alarm &a : m_alarms) {
        if (!a.enabled)
            continue;
        const QDateTime t = nextTime(a, now);
        if (t.isValid() && (!best.isValid() || t < best))
            best = t;
    }
    if (best != m_next) {
        m_next = best;
        emit nextAlarmChanged();
    }
}

void AlarmModel::sortAndSave()
{
    std::stable_sort(m_alarms.begin(), m_alarms.end(), [](const Alarm &x, const Alarm &y) {
        return x.hour * 60 + x.minute < y.hour * 60 + y.minute;
    });
    QJsonArray list;
    for (const Alarm &a : m_alarms) {
        QJsonArray days;
        for (int d : a.days)
            days.append(d);
        list.append(QJsonObject{
            {"id", a.id}, {"hour", a.hour}, {"minute", a.minute}, {"days", days},
            {"enabled", a.enabled}, {"label", a.label}, {"sound", a.sound}, {"vibrate", a.vibrate},
        });
    }
    QSaveFile file(m_path);
    if (file.open(QIODevice::WriteOnly)) {
        file.write(QJsonDocument(list).toJson());
        file.commit();
    }
}

int AlarmModel::indexOf(const QString &id) const
{
    for (int i = 0; i < m_alarms.size(); ++i)
        if (m_alarms.at(i).id == id)
            return i;
    return -1;
}
