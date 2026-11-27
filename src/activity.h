#pragma once

#include <QEvent>
#include <QKeyEvent>
#include <QObject>
#include <QWindow>

// Watches all input: reports user activity (for the screen saver) and turns
// the hardware buttons into signals.
class Activity : public QObject
{
    Q_OBJECT

public:
    using QObject::QObject;

    bool eventFilter(QObject *obj, QEvent *event) override
    {
        // Each event also passes through every item; only look at it once.
        if (!obj->isWindowType())
            return false;
        switch (event->type()) {
        case QEvent::TouchBegin:
        case QEvent::MouseButtonPress:
            emit activity();
            break;
        case QEvent::KeyPress:
        case QEvent::KeyRelease: {
            auto *key = static_cast<QKeyEvent *>(event);
            const bool power = key->key() == Qt::Key_PowerOff || key->key() == Qt::Key_PowerDown
                               || key->key() == Qt::Key_Sleep || key->nativeScanCode() == 124;
            const bool volume = key->key() == Qt::Key_VolumeUp || key->key() == Qt::Key_VolumeDown;
            if (!power && !volume)
                break;
            if (event->type() == QEvent::KeyPress && !key->isAutoRepeat()) {
                emit activity();
                if (power)
                    emit powerKey();
                else
                    emit volumeKey();
            }
            return true;
        }
        default:
            break;
        }
        return false;
    }

signals:
    void activity();
    void powerKey();
    void volumeKey();
};
