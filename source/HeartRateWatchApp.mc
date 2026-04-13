// HeartRateWatchApp.mc
// Monkey C watch app for Garmin vívoactive 5

import Toybox.Application;
import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Sensor;
import Toybox.System;
import Toybox.WatchUi;

class HeartRateWatchApp extends Application.AppBase {

    private var _view as HeartRateView;

    function initialize() {
        AppBase.initialize();
        _view = new HeartRateView();
    }

    function onStart(state as Lang.Dictionary?) as Void {
        Sensor.setEnabledSensors([Sensor.SENSOR_HEARTRATE]);
        Sensor.enableSensorEvents(method(:onSensorEvent));

        // Register for phone app messages so the channel is open
        Communications.registerForPhoneAppMessages(method(:onPhoneMessage));
    }

    function onStop(state as Lang.Dictionary?) as Void {
        Sensor.enableSensorEvents(null);
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        return [_view, new HeartRateDelegate()];
    }

    // Called when a message arrives from the iOS app (optional but opens channel)
    function onPhoneMessage(msg as Communications.PhoneAppMessage) as Void {
        System.println("Message from phone: " + msg.data);
    }

    function onSensorEvent(sensorInfo as Sensor.Info) as Void {
        var bpm = sensorInfo.heartRate;
        if (bpm == null) {
            return;
        }

        _view.updateBpm(bpm);

        // Transmit to iOS companion app
        var payload = { "bpm" => bpm };
        Communications.transmit(payload, null, new TransmitCallback());
        System.println("Transmitted BPM: " + bpm);
    }
}

class TransmitCallback extends Communications.ConnectionListener {

    function initialize() {
        ConnectionListener.initialize();
    }

    function onComplete() as Void {
        System.println("Transmit complete");
    }

    function onError() as Void {
        System.println("Transmit error");
    }
}

class HeartRateView extends WatchUi.View {

    private var _bpmText as Lang.String = "-- BPM";
    private var _logo as WatchUi.BitmapResource?;

    // RGB(224, 168, 206) = 0xE0A8CE
    const BACKGROUND_COLOR = 0xE0A8CE;

    function initialize() {
        View.initialize();
    }

    function onLayout(dc as Graphics.Dc) as Void {
        _logo = WatchUi.loadResource(Rez.Drawables.TopLogo) as WatchUi.BitmapResource;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        // Pink background
        dc.setColor(Graphics.COLOR_BLACK, BACKGROUND_COLOR);
        dc.clear();

        var cx = dc.getWidth() / 2;
        var cy = dc.getHeight() / 2;

        // Draw logo at top centre
        if (_logo != null) {
            dc.drawBitmap(cx - 100, dc.getHeight() * 0.20, _logo);
        }

        // BPM text centred
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(
            cx,
            cy,
            Graphics.FONT_LARGE,
            _bpmText,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER
        );
    }

    function updateBpm(bpm as Lang.Number) as Void {
        _bpmText = bpm.toString() + " BPM";
        WatchUi.requestUpdate();
    }
}

class HeartRateDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onBack() as Lang.Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}

function getApp() as HeartRateWatchApp {
    return Application.getApp() as HeartRateWatchApp;
}
