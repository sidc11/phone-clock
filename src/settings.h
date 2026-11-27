#pragma once

#include <QObject>
#include <QVariantMap>

// App settings, stored as JSON. QML binds to `values` and calls set().
class Settings : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap values READ values NOTIFY valuesChanged)

public:
    explicit Settings(const QString &dataDir, QObject *parent = nullptr);

    QVariantMap values() const { return m_values; }
    int integer(const QString &key) const { return m_values.value(key).toInt(); }
    bool flag(const QString &key) const { return m_values.value(key).toBool(); }
    QString text(const QString &key) const { return m_values.value(key).toString(); }

    Q_INVOKABLE void set(const QString &key, const QVariant &value);
    Q_INVOKABLE bool isNightHour(int hour) const;

signals:
    void valuesChanged();
    void changed(const QString &key);

private:
    void save() const;

    QString m_path;
    QVariantMap m_values;
};
