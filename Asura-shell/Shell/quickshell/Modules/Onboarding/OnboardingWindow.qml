import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Animations
import qs.Asura
import qs.Services
import "Steps"

PanelWindow {
    id: win

    property bool isPrimaryMonitor: true

    visible: OnboardingService.visible
    color: "transparent"

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "asura-onboarding"
    WlrLayershell.exclusionMode: ExclusionMode.Ignore
    WlrLayershell.keyboardFocus: (visible && isPrimaryMonitor)
        ? WlrKeyboardFocus.Exclusive
        : WlrKeyboardFocus.None

    readonly property int step: OnboardingService.currentStep
    readonly property int totalSteps: OnboardingService.totalSteps

    FocusScope {
        id: rootFocus

        anchors.fill: parent
        focus: win.visible && win.isPrimaryMonitor

        Keys.onEscapePressed: {
            if (OnboardingService.currentStep > 0)
                OnboardingService.prevStep();
        }

        Keys.onPressed: (event) => {
            if (win.step === OnboardingService.shortcutsChallengeStep
                && (event.modifiers & Qt.MetaModifier)
                && (event.key === Qt.Key_Slash || event.key === Qt.Key_Question)) {
                OnboardingService.markShortcutsChallengeCompleted();
                MenuService.openShortcutsOverlay(OnboardingService.targetMonitor);
                event.accepted = true;
            }
        }

        // Clean uniform dimmed scrim backdrop
        Rectangle {
            id: backdrop

            anchors.fill: parent
            color: Qt.alpha(Colors.m3SurfaceContainerLowest, 0.80)
            opacity: win.visible ? 1.0 : 0.0

            Behavior on opacity {
                NumberAnimation {
                    duration: Motion.dur(260)
                    easing.type: Easing.OutCubic
                }
            }
        }

        // Main centered Material 3 Expressive surface card (pure tonal elevation, no outer stroke)
        Rectangle {
            id: wizardCard

            visible: win.isPrimaryMonitor
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 920)
            height: Math.min(parent.height - 48, 650)
            radius: Math.max(24, Config.m3ContainerRadius)
            color: Colors.m3Surface
            clip: true

            scale: win.visible ? 1.0 : 0.96
            opacity: win.visible ? 1.0 : 0.0

            Behavior on scale {
                NumberAnimation {
                    duration: Motion.dur(320)
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Motion.dur(240)
                    easing.type: Easing.OutCubic
                }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                // Simplified M3 header: pill dots centered + close X button on right (no duplicate progress bar)
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 56

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 28
                        anchors.rightMargin: 20
                        spacing: 12

                        // Balanced left spacer (same width as close button) so pill dots stay dead-center
                        Item {
                            implicitWidth: 32
                            implicitHeight: 32
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        // Clickable pill-shaped progress dots
                        Row {
                            spacing: 7

                            Repeater {
                                model: win.totalSteps

                                delegate: Rectangle {
                                    required property int index

                                    readonly property bool isCurrent: index === win.step
                                    readonly property bool isDone: index < win.step

                                    width: isCurrent ? 30 : 9
                                    height: 9
                                    radius: 4.5
                                    color: isCurrent
                                        ? Colors.cfg.primary
                                        : (isDone ? Qt.alpha(Colors.cfg.primary, 0.48) : Colors.m3SurfaceContainerHigh)

                                    Behavior on width {
                                        NumberAnimation {
                                            duration: Motion.dur(240)
                                            easing.type: Easing.OutCubic
                                        }
                                    }

                                    Behavior on color {
                                        ColorAnimation {
                                            duration: Motion.dur(180)
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -5
                                        readonly property bool blockedDot: index > OnboardingService.shortcutsChallengeStep
                                            && !OnboardingService.canAdvanceCurrentStep
                                        cursorShape: blockedDot ? Qt.ArrowCursor : Qt.PointingHandCursor
                                        onClicked: {
                                            if (!blockedDot)
                                                OnboardingService.goToStep(index);
                                        }
                                    }
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        // M3 IconButton (borderless) to close
                        Rectangle {
                            implicitWidth: 32
                            implicitHeight: 32
                            radius: 16
                            color: closeMouse.containsMouse ? Colors.m3SurfaceContainerHigh : "transparent"

                            Behavior on color {
                                ColorAnimation {
                                    duration: Motion.dur(140)
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: "close"
                                font.family: "Material Symbols Rounded"
                                font.pixelSize: 18
                                color: Colors.cfg.textSecondary
                            }

                            MouseArea {
                                id: closeMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: OnboardingService.close(true)
                            }
                        }
                    }
                }

                // Step content stage with smooth fade/slide transition
                Item {
                    id: stageContainer

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    property real stageOpacity: 1.0
                    property real stageOffsetX: 0.0

                    Connections {
                        target: OnboardingService
                        function onCurrentStepChanged() {
                            if (Motion.reduce) {
                                stageContainer.stageOpacity = 1.0;
                                stageContainer.stageOffsetX = 0.0;
                                return;
                            }
                            stepTransitionAnim.restart();
                        }
                    }

                    ParallelAnimation {
                        id: stepTransitionAnim

                        NumberAnimation {
                            target: stageContainer
                            property: "stageOpacity"
                            from: 0.0
                            to: 1.0
                            duration: Motion.dur(240)
                            easing.type: Easing.OutCubic
                        }
                        NumberAnimation {
                            target: stageContainer
                            property: "stageOffsetX"
                            from: 18
                            to: 0
                            duration: Motion.dur(260)
                            easing.type: Easing.OutCubic
                        }
                    }

                    StackLayout {
                        id: stepStack

                        anchors.fill: parent
                        anchors.leftMargin: 32
                        anchors.rightMargin: 32
                        anchors.topMargin: 4
                        anchors.bottomMargin: 12
                        currentIndex: win.step
                        opacity: stageContainer.stageOpacity
                        transform: Translate {
                            x: stageContainer.stageOffsetX
                        }

                        StepWelcomeLanguage {
                            isActive: win.visible && win.step === 0
                        }

                        StepKeyboard {
                            isActive: win.visible && win.step === 1
                        }

                        StepTimeClock {
                            isActive: win.visible && win.step === 2
                        }

                        StepAppearance {
                            isActive: win.visible && win.step === 3
                        }

                        StepWindowGuide {
                            isActive: win.visible && win.step === 4
                        }

                        StepLauncherGuide {
                            isActive: win.visible && win.step === 5
                        }

                        StepBasicsGuide {
                            isActive: win.visible && win.step === 6
                        }

                        StepShortcutsChallenge {
                            isActive: win.visible && win.step === 7
                        }

                        StepFinish {
                            isActive: win.visible && win.step === 8
                        }
                    }
                }

                // Tonal M3 bottom navigation bar (surfaceContainerLow, no divider border)
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 72
                    color: Colors.m3SurfaceContainerLow

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 28
                        anchors.rightMargin: 28
                        spacing: 10

                        // M3 TextButton: Back
                        Rectangle {
                            visible: win.step > 0
                            implicitWidth: backRow.implicitWidth + 24
                            implicitHeight: 40
                            radius: 20
                            color: backMouse.containsMouse ? Colors.m3SurfaceContainerHigh : "transparent"

                            Behavior on color {
                                ColorAnimation {
                                    duration: Motion.dur(140)
                                }
                            }

                            RowLayout {
                                id: backRow

                                anchors.centerIn: parent
                                spacing: 6

                                Text {
                                    text: "arrow_back"
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 18
                                    color: Colors.cfg.textBright
                                }

                                Text {
                                    text: I18n.tr("Back")
                                    font.family: "Google Sans"
                                    font.pixelSize: 14
                                    font.bold: true
                                    color: Colors.cfg.textBright
                                }
                            }

                            MouseArea {
                                id: backMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: OnboardingService.prevStep()
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        // M3 TextButton: Skip (steps 1..5; hidden on gated shortcuts challenge)
                        Rectangle {
                            visible: win.step >= 1
                                && win.step <= win.totalSteps - 2
                                && win.step !== OnboardingService.shortcutsChallengeStep
                            implicitWidth: skipLabel.implicitWidth + 24
                            implicitHeight: 40
                            radius: 20
                            color: skipMouse.containsMouse ? Colors.m3SurfaceContainerHigh : "transparent"

                            Behavior on color {
                                ColorAnimation {
                                    duration: Motion.dur(140)
                                }
                            }

                            Text {
                                id: skipLabel

                                anchors.centerIn: parent
                                text: I18n.tr("Skip")
                                font.family: "Google Sans"
                                font.pixelSize: 13
                                font.bold: true
                                color: Colors.cfg.textSecondary
                            }

                            MouseArea {
                                id: skipMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: OnboardingService.nextStep()
                            }
                        }

                        // M3 FilledButton pill: Continue / Get Started / Finish (locked with countdown on challenge step)
                        Rectangle {
                            id: nextBtn
                            readonly property bool canAdvance: OnboardingService.canAdvanceCurrentStep

                            implicitWidth: nextRow.implicitWidth + 34
                            implicitHeight: 42
                            radius: 21
                            color: !nextBtn.canAdvance
                                ? Colors.m3SurfaceContainerHigh
                                : (nextMouse.containsMouse ? Qt.lighter(Colors.cfg.primary, 1.07) : Colors.cfg.primary)

                            Behavior on color {
                                ColorAnimation {
                                    duration: Motion.dur(140)
                                }
                            }

                            RowLayout {
                                id: nextRow

                                anchors.centerIn: parent
                                spacing: 8

                                Text {
                                    text: {
                                        if (!nextBtn.canAdvance)
                                            return I18n.tr("Continue (%1s)").arg(OnboardingService.shortcutsChallengeRemaining);
                                        if (win.step === 0)
                                            return I18n.tr("Get Started");
                                        if (win.step === win.totalSteps - 1)
                                            return I18n.tr("Start using Asura");
                                        return I18n.tr("Continue");
                                    }
                                    font.family: "Google Sans"
                                    font.pixelSize: 14
                                    font.bold: true
                                    color: nextBtn.canAdvance ? Colors.cfg.on_primary : Colors.cfg.textSecondary
                                }

                                Text {
                                    text: !nextBtn.canAdvance
                                        ? "lock"
                                        : (win.step === win.totalSteps - 1 ? "check" : "arrow_forward")
                                    font.family: "Material Symbols Rounded"
                                    font.pixelSize: 18
                                    color: nextBtn.canAdvance ? Colors.cfg.on_primary : Colors.cfg.textSecondary
                                }
                            }

                            MouseArea {
                                id: nextMouse

                                anchors.fill: parent
                                enabled: nextBtn.canAdvance
                                hoverEnabled: true
                                cursorShape: nextBtn.canAdvance ? Qt.PointingHandCursor : Qt.ForbiddenCursor
                                onClicked: OnboardingService.nextStep()
                            }
                        }
                    }
                }
            }
        }
    }
}
