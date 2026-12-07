import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import "../Colors.js" as C

StatusText {
    text: {
        var sink = Pipewire.defaultAudioSink
        if (!sink) return "[-- ■■]"
        if (sink.audio.muted) return "[muted ■■]"
        return "[" + Math.round(sink.audio.volume * 100) + "% ■■]"
    }
}
