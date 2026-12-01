import Toybox.Activity;
import Toybox.Application;
import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

// Indoor Bike Coach data field.
// Screen: ride time, cadence (green = on target, orange = under) and heart rate.
// Alerts: SPIN when cadence is under target for 15 s, EASY when HR is over the
// ceiling for 20 s. Quiet for the first 3 minutes and whenever you stop pedaling.
class BikeCoachField extends WatchUi.DataField {

    private const SHOW_ALERT_SECS = 6;
    private const SECS_PER_WEEK = 604800;

    private var _engine as BikeEngine;
    private var _t as Number = 0;
    private var _lastTick as Number = -1;
    private var _hr as Number? = null;
    private var _cad as Number? = null;
    private var _alertText as String = "";
    private var _alertUntil as Number = 0;
    private var _targetReady as Boolean = false;
    private var _beachOn as Boolean = true;
    private var _beach as WatchUi.BitmapResource? = null;

    function initialize() {
        DataField.initialize();
        _engine = new BikeEngine();
        loadSettings();
    }

    // ---- settings ---------------------------------------------------------

    function loadSettings() as Void {
        _engine.hrCeiling = readNum("hrCeiling", 132);
        _beachOn = readBool("beachOn", true);
        _targetReady = false;   // recomputed when the ride starts
        _engine.cadTarget = readNum("cadStart", 80);
    }

    private function readNum(key as String, fallback as Number) as Number {
        try {
            var v = Application.Properties.getValue(key);
            if (v instanceof Number) {
                return v;
            }
            if (v instanceof Float || v instanceof Double) {
                return v.toNumber();
            }
        } catch (e) {
        }
        return fallback;
    }

    private function readBool(key as String, fallback as Boolean) as Boolean {
        try {
            var v = Application.Properties.getValue(key);
            if (v instanceof Boolean) {
                return v;
            }
        } catch (e) {
        }
        return fallback;
    }

    // Target = start + step for each full week since the first ride, up to max.
    private function computeTarget() as Number {
        var now = Time.now().value();
        var first = readNum("firstRide", 0);
        if (first <= 0) {
            first = now;
            try {
                Application.Properties.setValue("firstRide", now);
            } catch (e) {
            }
        }
        var weeks = (now - first) / SECS_PER_WEEK;
        return weeklyTarget(readNum("cadStart", 80), readNum("cadStep", 2), readNum("cadMax", 88), weeks);
    }

    // ---- activity lifecycle --------------------------------------------

    function onTimerStart() as Void {
        if (!_targetReady) {
            _engine.cadTarget = computeTarget();
            _targetReady = true;
        }
    }

    function onTimerReset() as Void {
        _engine.reset();
        _lastTick = -1;
        _alertText = "";
        _alertUntil = 0;
        loadSettings();
    }

    // ---- main loop ------------------------------------------------------

    function compute(info as Activity.Info) as Void {
        _t = (info.timerTime == null) ? 0 : (info.timerTime as Number) / 1000;
        _hr = info.currentHeartRate;
        _cad = info.currentCadence;
        if (_t == _lastTick) {
            return;   // paused: no alerts
        }
        _lastTick = _t;
        var alert = _engine.tick(_t, _hr, _cad);
        if (alert == ALERT_SPIN) {
            _alertText = "SPIN " + _engine.cadTarget + "+";
            _alertUntil = _t + SHOW_ALERT_SECS;
            buzz([100, 500, 0, 150, 100, 500, 0, 150, 100, 500]);   // 3 long pulses: hard to miss
            tone(Attention.TONE_ALERT_HI);
        } else if (alert == ALERT_EASY) {
            _alertText = "EASY";
            _alertUntil = _t + SHOW_ALERT_SECS;
            buzz([100, 400, 0, 200, 100, 400]);
            tone(Attention.TONE_ALERT_LO);
        }
    }

    // ---- screen ---------------------------------------------------------

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Graphics.COLOR_TRANSPARENT, Graphics.COLOR_BLACK);
        dc.clear();

        var time = clock(_t);
        var hrText = (_hr == null) ? "--" : _hr.toString();
        var cadText = (_cad == null) ? "--" : _cad.toString();
        var alerting = _t < _alertUntil;

        var small = Graphics.FONT_MEDIUM;
        var big = Graphics.FONT_NUMBER_MEDIUM;
        var need = dc.getFontHeight(small) * 2 + dc.getFontHeight(big);

        if (h < need) {
            // Small slot: one line, "12:34  82  121"
            var line = alerting ? _alertText : time + "  " + cadText + "  " + hrText;
            dc.setColor(alerting ? Graphics.COLOR_YELLOW : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h / 2, Graphics.FONT_SMALL, line,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            return;
        }

        // Full screen: beach picture, then time / cadence / heart rate
        if (_beachOn) {
            if (_beach == null) {
                try {
                    _beach = WatchUi.loadResource(Rez.Drawables.Beach) as WatchUi.BitmapResource;
                } catch (e) {
                    _beachOn = false;   // not enough memory: plain screen
                }
            }
            if (_beach != null) {
                var b = _beach as WatchUi.BitmapResource;
                dc.drawBitmap((w - b.getWidth()) / 2, (h - b.getHeight()) / 2, b);
            }
        }
        var top = Graphics.TEXT_JUSTIFY_CENTER;
        var gap = (h - need) / 4;
        var y = gap;
        outlined(dc, w / 2, y, small, time, Graphics.COLOR_WHITE, top);
        y += dc.getFontHeight(small) + gap;

        if (alerting) {
            outlined(dc, w / 2, y + dc.getFontHeight(big) / 2, Graphics.FONT_LARGE, _alertText, Graphics.COLOR_YELLOW,
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            outlined(dc, w / 2, y, big, cadText, cadColor(), top);
        }
        y += dc.getFontHeight(big) + gap;

        var over = _hr != null && _hr > _engine.hrCeiling;
        outlined(dc, w / 2, y, small, "HR " + hrText, over ? Graphics.COLOR_RED : Graphics.COLOR_WHITE, top);
    }

    // Text with a black outline so it reads on top of the picture.
    private function outlined(dc as Graphics.Dc, x as Number, y as Number, font as Graphics.FontType,
            text as String, color as Graphics.ColorType, just as Number) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        for (var dx = -3; dx <= 3; dx += 3) {
            for (var dy = -3; dy <= 3; dy += 3) {
                if (dx != 0 || dy != 0) {
                    dc.drawText(x + dx, y + dy, font, text, just);
                }
            }
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, just);
    }

    private function cadColor() as Number {
        if (_cad == null || _cad < _engine.STOPPED) {
            return Graphics.COLOR_WHITE;
        }
        return (_cad >= _engine.cadTarget) ? Graphics.COLOR_GREEN : Graphics.COLOR_ORANGE;
    }

    private function clock(secs as Number) as String {
        var hrs = secs / 3600;
        var mins = (secs % 3600) / 60;
        var s = (secs % 60).format("%02d");
        return (hrs > 0) ? hrs + ":" + mins.format("%02d") + ":" + s : mins + ":" + s;
    }

    // ---- sounds and vibrations ---------------------------------------------

    // pattern = [duty, ms, duty, ms, ...]
    private function buzz(pattern as Array<Number>) as Void {
        if (!(Attention has :vibrate) || !System.getDeviceSettings().vibrateOn) {
            return;
        }
        var profile = [] as Array<Attention.VibeProfile>;
        for (var i = 0; i + 1 < pattern.size(); i += 2) {
            profile.add(new Attention.VibeProfile(pattern[i], pattern[i + 1]));
        }
        Attention.vibrate(profile);
    }

    private function tone(t as Attention.Tone) as Void {
        if (Attention has :playTone && System.getDeviceSettings().tonesOn) {
            Attention.playTone(t);
        }
    }
}
