import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class BikeCoachApp extends Application.AppBase {

    private var _field as BikeCoachField?;

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        _field = new BikeCoachField();
        return [ _field ];
    }

    function onSettingsChanged() as Void {
        if (_field != null) {
            _field.loadSettings();
        }
        WatchUi.requestUpdate();
    }
}
