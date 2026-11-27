#pragma once

#include <QString>

// Per-device settings. Everything is auto-detected; a profile file
// (/etc/phone-clock/device.conf, see devices/) only fills in what a
// particular phone needs on top, e.g. which ALSA mixer controls to raise.
struct DeviceConfig
{
    bool kiosk = false;          // running full screen on a device (not on a desktop)
    double scale = 0;            // Qt scale factor; 0 = pick from the screen size

    QString pcm;                 // ALSA playback device; empty = ask UCM, then "default"
    QString ucmCard = "hw:0";
    QString ucmVerb = "HiFi";
    QString ucmDevice = "Speaker";
    QString mixerCard = "0";
    QString mixerControls;       // "Name=value;Name=value" set before ringing

    QString chargeMethod;        // empty = auto: threshold | behaviour | input_current_limit | none

    static DeviceConfig load();
    static double screenScale();  // from the connected DRM mode, aiming at ~411 dp wide
};
