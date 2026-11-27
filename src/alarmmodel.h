#pragma once

#include <QAbstractListModel>
#include <QDateTime>

struct Alarm
{
    QString id;
    int hour = 7;
    int minute = 0;
    QList<int> days;      // 0 = Monday ... 6 = Sunday; empty = ring once
    bool enabled = true;
    QString label;
    QString sound;        // empty = default sound from settings
    bool vibrate = true;
};

class AlarmModel : public QAbstractListModel
{
    Q_OBJECT
    Q_PROPERTY(int count READ count NOTIFY countChanged)
    Q_PROPERTY(QDateTime nextAlarm READ nextAlarm NOTIFY nextAlarmChanged)

public:
    enum Roles {
        AlarmIdRole = Qt::UserRole + 1,
        HourRole,
        MinuteRole,
        DaysRole,
        IsOnRole,
        LabelRole,
        SoundRole,
        VibrateRole,
    };

    explicit AlarmModel(const QString &dataDir, QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    int count() const { return int(m_alarms.size()); }
    QDateTime nextAlarm() const { return m_next; }

    Q_INVOKABLE QString add(int hour, int minute);
    Q_INVOKABLE void setField(const QString &id, const QString &field, const QVariant &value);
    Q_INVOKABLE void remove(const QString &id);
    Q_INVOKABLE QString firstId() const;

    // Alarms that should ring in the minute that `now` falls in.
    QList<Alarm> due(const QDateTime &now) const;
    static QDateTime nextTime(const Alarm &alarm, const QDateTime &now);

public slots:
    void refreshNext();

signals:
    void countChanged();
    void nextAlarmChanged();

private:
    void sortAndSave();
    int indexOf(const QString &id) const;

    QString m_path;
    QList<Alarm> m_alarms;
    QDateTime m_next;
};
