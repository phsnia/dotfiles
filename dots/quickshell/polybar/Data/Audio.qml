pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
  readonly property var sink: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null
  readonly property bool muted: !sink || sink.muted
  readonly property int percent: sink ? Math.round(sink.volume * 100) : 0

  PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

  function toggleMute() { if (sink) sink.muted = !sink.muted }
  function step(delta) { if (sink) sink.volume = Math.max(0, Math.min(1, sink.volume + delta)) }
}
