import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.Services

Scope {
    id: root

    required property var screen
    readonly property int cornerRadius: {
        var winR = Math.max(0, Number(WindowService.rounding || 0));
        if (winR <= 0)
            return 0;
        var gap = Math.max(0, Number(WindowService.gapsOut || 0));
        return Math.min(36, Math.round(winR + gap));
    }
    readonly property color cornerColor: "#000000"
    readonly property string screenName: screen ? screen.name : "default"

    // Use 4 tiny corner surfaces instead of one full-screen Overlay PanelWindow
    // so we avoid allocating/compositing a full-screen ARGB swapchain on every monitor.

    PanelWindow {
        screen: root.screen
        visible: root.cornerRadius > 0
        WlrLayershell.namespace: "asura-screen-corners-tl-" + root.screenName
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        color: "transparent"
        implicitWidth: Math.max(1, root.cornerRadius)
        implicitHeight: Math.max(1, root.cornerRadius)
        mask: Region {}

        anchors {
            top: true
            left: true
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: 0
                fillColor: root.cornerColor
                pathHints: ShapePath.PathSolid & ShapePath.PathNonIntersecting
                startX: 0
                startY: 0

                PathLine {
                    x: 0
                    y: root.cornerRadius
                }

                PathAngleArc {
                    moveToStart: false
                    centerX: root.cornerRadius
                    centerY: root.cornerRadius
                    radiusX: root.cornerRadius
                    radiusY: root.cornerRadius
                    startAngle: 180
                    sweepAngle: 90
                }

                PathLine {
                    x: 0
                    y: 0
                }
            }
        }
    }

    PanelWindow {
        screen: root.screen
        visible: root.cornerRadius > 0
        WlrLayershell.namespace: "asura-screen-corners-tr-" + root.screenName
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        color: "transparent"
        implicitWidth: Math.max(1, root.cornerRadius)
        implicitHeight: Math.max(1, root.cornerRadius)
        mask: Region {}

        anchors {
            top: true
            right: true
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: 0
                fillColor: root.cornerColor
                pathHints: ShapePath.PathSolid & ShapePath.PathNonIntersecting
                startX: root.cornerRadius
                startY: 0

                PathLine {
                    x: 0
                    y: 0
                }

                PathAngleArc {
                    moveToStart: false
                    centerX: 0
                    centerY: root.cornerRadius
                    radiusX: root.cornerRadius
                    radiusY: root.cornerRadius
                    startAngle: 270
                    sweepAngle: 90
                }

                PathLine {
                    x: root.cornerRadius
                    y: 0
                }
            }
        }
    }

    PanelWindow {
        screen: root.screen
        visible: root.cornerRadius > 0
        WlrLayershell.namespace: "asura-screen-corners-bl-" + root.screenName
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        color: "transparent"
        implicitWidth: Math.max(1, root.cornerRadius)
        implicitHeight: Math.max(1, root.cornerRadius)
        mask: Region {}

        anchors {
            bottom: true
            left: true
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: 0
                fillColor: root.cornerColor
                pathHints: ShapePath.PathSolid & ShapePath.PathNonIntersecting
                startX: 0
                startY: root.cornerRadius

                PathLine {
                    x: root.cornerRadius
                    y: root.cornerRadius
                }

                PathAngleArc {
                    moveToStart: false
                    centerX: root.cornerRadius
                    centerY: 0
                    radiusX: root.cornerRadius
                    radiusY: root.cornerRadius
                    startAngle: 90
                    sweepAngle: 90
                }

                PathLine {
                    x: 0
                    y: root.cornerRadius
                }
            }
        }
    }

    PanelWindow {
        screen: root.screen
        visible: root.cornerRadius > 0
        WlrLayershell.namespace: "asura-screen-corners-br-" + root.screenName
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        color: "transparent"
        implicitWidth: Math.max(1, root.cornerRadius)
        implicitHeight: Math.max(1, root.cornerRadius)
        mask: Region {}

        anchors {
            bottom: true
            right: true
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeWidth: 0
                fillColor: root.cornerColor
                pathHints: ShapePath.PathSolid & ShapePath.PathNonIntersecting
                startX: root.cornerRadius
                startY: root.cornerRadius

                PathLine {
                    x: 0
                    y: root.cornerRadius
                }

                PathAngleArc {
                    moveToStart: false
                    centerX: 0
                    centerY: 0
                    radiusX: root.cornerRadius
                    radiusY: root.cornerRadius
                    startAngle: 90
                    sweepAngle: -90
                }

                PathLine {
                    x: root.cornerRadius
                    y: root.cornerRadius
                }
            }
        }
    }
}
