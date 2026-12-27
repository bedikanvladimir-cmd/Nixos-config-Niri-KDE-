{pkgs, ...}:

{
  environment.systemPackages = with pkgs; [
    (pkgs.writeTextDir "share/sddm/themes/dynamic-theme/metadata.desktop" ''
      [SddmGreeterTheme]
      Name=Dynamic Session Theme
      MainScript=Main.qml
      QtVersion=6
    '')

    (pkgs.writeTextDir "share/sddm/themes/dynamic-theme/Main.qml" ''
      import QtQuick
      import QtQuick.Controls
      import QtMultimedia
      import SddmComponents 2.0

      Rectangle {
          id: root
          width: 1920
          height: 1080
          color: "#050506"

          property int currentSessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
          property int currentUserIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
          property string currentSessionName: ""
          property string currentUserName: "Lohotronya"
          property int niriIndex: 0
          property int plasmaIndex: 0

          Repeater {
              model: sessionModel
              delegate: Item {
                  Component.onCompleted: {
                      var n = name.toLowerCase();
                      if (n.indexOf("niri") !== -1) root.niriIndex = index;
                      if (n.indexOf("plasma") !== -1) root.plasmaIndex = index;
                      if (index === root.currentSessionIndex) root.currentSessionName = name;
                  }
              }
          }

          Repeater {
              model: userModel
              delegate: Item {
                  Component.onCompleted: {
                      if (index === root.currentUserIndex) root.currentUserName = name;
                  }
              }
          }

          property bool isNiri: currentSessionName.toLowerCase().indexOf("niri") !== -1
          property color accentColor: isNiri ? "#ff2a2a" : "#00c896"
          Behavior on accentColor { ColorAnimation { duration: 300 } }
          MediaPlayer {
              id: kdePlayer
              source: "file://${./wallpapers/kde.mp4}"
              loops: MediaPlayer.Infinite
              videoOutput: kdeVideo
              Component.onCompleted: play()
          }
          VideoOutput {
              id: kdeVideo
              anchors.fill: parent
              fillMode: VideoOutput.PreserveAspectCrop
              opacity: isNiri ? 0.0 : 1.0
              Behavior on opacity { NumberAnimation { duration: 450 } }
          }

          MediaPlayer {
              id: niriPlayer
              source: "file://${./wallpapers/niri.mp4}"
              loops: MediaPlayer.Infinite
              videoOutput: niriVideo
              Component.onCompleted: play()
          }
          VideoOutput {
              id: niriVideo
              anchors.fill: parent
              fillMode: VideoOutput.PreserveAspectCrop
              opacity: isNiri ? 1.0 : 0.0
              Behavior on opacity { NumberAnimation { duration: 450 } }
          }

          Rectangle { anchors.fill: parent; color: "#66050506" }

          Column {
              anchors.bottom: loginCard.top
              anchors.bottomMargin: 28
              anchors.horizontalCenter: parent.horizontalCenter
              spacing: 4

              Text {
                  id: clockText
                  color: "#ffffff"
                  font.family: "JetBrainsMono Nerd Font"
                  font.pixelSize: 54
                  font.bold: true
                  anchors.horizontalCenter: parent.horizontalCenter
                  text: Qt.formatTime(new Date(), "HH:mm")
              }
              Text {
                  id: dateText
                  color: "#a1a1aa"
                  font.family: "JetBrainsMono Nerd Font"
                  font.pixelSize: 15
                  anchors.horizontalCenter: parent.horizontalCenter
                  text: Qt.formatDate(new Date(), "dddd, dd MMMM")
              }
              Timer {
                  interval: 1000
                  running: true
                  repeat: true
                  onTriggered: {
                      clockText.text = Qt.formatTime(new Date(), "HH:mm");
                      dateText.text = Qt.formatDate(new Date(), "dddd, dd MMMM");
                  }
              }
          }
          Rectangle {
              id: loginCard
              anchors.centerIn: parent
              anchors.verticalCenterOffset: 30
              width: 380
              height: 270
              radius: 18
              color: "#d90c0c0e"
              border.color: root.accentColor
              border.width: 2

              Column {
                  anchors.centerIn: parent
                  spacing: 16
                  width: 310

                  Rectangle {
                      width: parent.width
                      height: 32
                      color: "transparent"

                      Text {
                          text: "USER // " + root.currentUserName.toUpperCase()
                          color: "#e4e4e7"
                          font.family: "JetBrainsMono Nerd Font"
                          font.pixelSize: 14
                          font.bold: true
                          anchors.left: parent.left
                          anchors.verticalCenter: parent.verticalCenter
                      }

                      Text {
                          text: "[сменить]"
                          color: root.accentColor
                          font.family: "JetBrainsMono Nerd Font"
                          font.pixelSize: 12
                          anchors.right: parent.right
                          anchors.verticalCenter: parent.verticalCenter
                          visible: userModel.count > 1

                          MouseArea {
                              anchors.fill: parent
                              cursorShape: Qt.PointingHandCursor
                              onClicked: {
                                  root.currentUserIndex = (root.currentUserIndex + 1) % userModel.count;
                                  for (var i = 0; i < userRepeater.count; i++) {
                                      if (i === root.currentUserIndex) root.currentUserName = userRepeater.itemAt(i).uName;
                                  }
                              }
                          }
                      }

                      Repeater {
                          id: userRepeater
                          model: userModel
                          delegate: Item { property string uName: name }
                      }
                  }

                  Row {
                      width: parent.width
                      spacing: 10

                      Rectangle {
                          width: (parent.width - 10) / 2
                          height: 40
                          radius: 10
                          color: root.isNiri ? "#26ff2a2a" : "#18181c"
                          border.color: root.isNiri ? "#ff2a2a" : "#27272a"
                          border.width: 1.5
                          Text {
                              text: "NIRI"
                              color: root.isNiri ? "#ff2a2a" : "#a1a1aa"
                              font.family: "JetBrainsMono Nerd Font"
                              font.bold: true
                              font.pixelSize: 14
                              anchors.centerIn: parent
                          }
                          MouseArea {
                              anchors.fill: parent
                              cursorShape: Qt.PointingHandCursor
                              onClicked: {
                                  root.currentSessionIndex = root.niriIndex;
                                  root.currentSessionName = "niri";
                                  passwordInput.forceActiveFocus();
                              }
                          }
                      }

                      Rectangle {
                          width: (parent.width - 10) / 2
                          height: 40
                          radius: 10
                          color: !root.isNiri ? "#2600c896" : "#18181c"
                          border.color: !root.isNiri ? "#00c896" : "#27272a"
                          border.width: 1.5
                          Text {
                              text: "PLASMA 6"
                              color: !root.isNiri ? "#00c896" : "#a1a1aa"
                              font.family: "JetBrainsMono Nerd Font"
                              font.bold: true
                              font.pixelSize: 14
                              anchors.centerIn: parent
                          }
                          MouseArea {
                              anchors.fill: parent
                              cursorShape: Qt.PointingHandCursor
                              onClicked: {
                                  root.currentSessionIndex = root.plasmaIndex;
                                  root.currentSessionName = "plasma";
                                  passwordInput.forceActiveFocus();
                              }
                          }
                      }
                  }
                  TextField {
                      id: passwordInput
                      width: parent.width
                      height: 42
                      placeholderText: "Введите пароль..."
                      placeholderTextColor: "#71717a"
                      color: "#ffffff"
                      font.family: "JetBrainsMono Nerd Font"
                      font.pixelSize: 14
                      echoMode: TextInput.Password
                      focus: true
                      leftPadding: 14

                      background: Rectangle {
                          radius: 10
                          color: "#141418"
                          border.color: passwordInput.activeFocus ? root.accentColor : "#27272a"
                          border.width: 1.5
                      }

                      onAccepted: sddm.login(root.currentUserName, passwordInput.text, root.currentSessionIndex)
                  }

                  Text {
                      id: errorText
                      text: ""
                      color: "#ff4a4a"
                      font.family: "JetBrainsMono Nerd Font"
                      font.pixelSize: 12
                      anchors.horizontalCenter: parent.horizontalCenter
                  }
              }
          }

          Row {
              anchors.bottom: parent.bottom
              anchors.bottomMargin: 24
              anchors.horizontalCenter: parent.horizontalCenter
              spacing: 24

              Text {
                  text: "⟳ Перезагрузка"
                  color: "#a1a1aa"
                  font.family: "JetBrainsMono Nerd Font"
                  font.pixelSize: 13
                  MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sddm.reboot() }
              }
              Text {
                  text: "⏻ Выключение"
                  color: "#a1a1aa"
                  font.family: "JetBrainsMono Nerd Font"
                  font.pixelSize: 13
                  MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sddm.powerOff() }
              }
          }

          Connections {
              target: sddm
              function onLoginFailed() {
                  errorText.text = "Неверный пароль";
                  passwordInput.text = "";
                  passwordInput.forceActiveFocus();
              }
          }
      }
    '')
  ];
}
