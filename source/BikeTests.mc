import Toybox.Lang;
import Toybox.Test;

// Scripted rides through BikeEngine. Build with -t, run with monkeydo /t.

(:debug)
function ride(e as BikeEngine, t0 as Number, secs as Number, hr as Number?, cad as Number?,
        c as Array<Number>) as Number {
    for (var t = t0; t < t0 + secs; t++) {
        c[e.tick(t, hr, cad)] += 1;
    }
    return t0 + secs;
}

(:debug)
function counts() as Array<Number> {
    return [0, 0, 0];
}

// 30 min at 82 rpm, HR 124 (like the Nov 30 test ride): silent.
(:test)
function quietSteadyRide(logger as Logger) as Boolean {
    var c = counts();
    ride(new BikeEngine(), 0, 1800, 124, 82, c);
    return c[ALERT_SPIN] + c[ALERT_EASY] == 0;
}

// Slow and hard during warm-up: nothing for the first 3 minutes.
(:test)
function warmupIsQuiet(logger as Logger) as Boolean {
    var c = counts();
    ride(new BikeEngine(), 0, 180, 150, 60, c);
    return c[ALERT_SPIN] + c[ALERT_EASY] == 0;
}

// 75 rpm for 2 min after warm-up: SPIN after 15 s, then once a minute -> 2.
(:test)
function spinWhenSlow(logger as Logger) as Boolean {
    var c = counts();
    var e = new BikeEngine();
    var t = ride(e, 0, 180, 120, 82, c);
    ride(e, t, 120, 120, 75, c);
    logger.debug("spin=" + c[ALERT_SPIN]);
    return c[ALERT_SPIN] == 2 && c[ALERT_EASY] == 0;
}

// Short dip (10 s) under target never alerts.
(:test)
function shortDipIgnored(logger as Logger) as Boolean {
    var c = counts();
    var e = new BikeEngine();
    var t = ride(e, 0, 300, 120, 82, c);
    t = ride(e, t, 10, 120, 70, c);
    ride(e, t, 300, 120, 82, c);
    return c[ALERT_SPIN] == 0;
}

// Stopped or coasting (cadence under 30, or no sensor) never alerts.
(:test)
function stoppedIsQuiet(logger as Logger) as Boolean {
    var c = counts();
    var e = new BikeEngine();
    var t = ride(e, 0, 300, 110, 0, c);
    ride(e, t, 300, 110, null, c);
    return c[ALERT_SPIN] == 0;
}

// HR 140 for 2 min: EASY after 20 s, then once a minute -> 2. HR wins over SPIN.
(:test)
function easyWhenHrHigh(logger as Logger) as Boolean {
    var c = counts();
    var e = new BikeEngine();
    var t = ride(e, 0, 180, 120, 82, c);
    ride(e, t, 120, 140, 82, c);
    logger.debug("easy=" + c[ALERT_EASY]);
    return c[ALERT_EASY] == 2;
}

// Target: 80, +2 a week, capped at 88.
(:test)
function weeklyTargetSteps(logger as Logger) as Boolean {
    return weeklyTarget(80, 2, 88, 0) == 80 && weeklyTarget(80, 2, 88, 3) == 86
        && weeklyTarget(80, 2, 88, 10) == 88;
}
