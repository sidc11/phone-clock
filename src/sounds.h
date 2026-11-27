#pragma once

#include <QString>
#include <QVariantList>
#include <QVector>

// Alarm tones are synthesized in code, so the project carries no audio
// files and every tone is free to use.
namespace Sounds {

// [{value: id, text: name}, ...] in display order.
QVariantList list();
QString name(const QString &id);

// 16-bit mono samples at 44.1 kHz for one loop of the tone (cached).
const QVector<qint16> &samples(const QString &id);

}
