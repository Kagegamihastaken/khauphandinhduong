import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Dialog {
    id: aboutDialog
    title: "Giới thiệu"
    modal: true
    Overlay.modal: Rectangle {
        color: "#80000000"
        Behavior on opacity {
            NumberAnimation {
                duration: 220
                easing.type: Easing.InOutQuad
            }
        }
    }
    width: 440
    padding: 20
    enter: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: 180
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                property: "scale"
                from: 0.94
                to: 1
                duration: 180
                easing.type: Easing.OutCubic
            }
        }
    }
    exit: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "opacity"
                to: 0
                duration: 130
                easing.type: Easing.InCubic
            }
            NumberAnimation {
                property: "scale"
                to: 0.96
                duration: 130
                easing.type: Easing.InCubic
            }
        }
    }

    background: Rectangle {
        color: "#ffffff"
        radius: 12
        border.color: "#d9e7ef"
    }

    header: Label {
        leftPadding: 20
        rightPadding: 20
        topPadding: 18
        text: "Giới thiệu"
        color: "#17384c"
        font.pixelSize: 18
        font.bold: true
    }

    contentItem: ColumnLayout {
        width: 380
        spacing: 12
        RowLayout {
            Layout.fillWidth: true
            Label {
                Layout.fillWidth: true
                text: "Khẩu phần dinh dưỡng"
                font.pixelSize: 20
                font.bold: true
                color: "#17384c"
            }
            Image {
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64
                source: "qrc:/qt/qml/NutritionApp/image/icon_about.png"
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
        }
        Label {
            Layout.fillWidth: true
            text: "Sản phẩm được phát triển bởi Đỗ Việt Huy bằng C++ và Qt Quick.\n\nSử dụng Boost, physfs, cpptrace, fmt, HiGHS, JSON, magic_enum và Qt.\n\nPhần mềm giúp tìm chi phí thấp nhất mà vẫn đáp ứng nhu cầu dinh dưỡng."
            color: "#354d5d"
            wrapMode: Text.Wrap
        }
    }

    footer: RowLayout {
        Button {
            id: aboutCloseButton
            text: "Đóng"
            Layout.alignment: Qt.AlignRight
            Layout.preferredWidth: 88
            Layout.preferredHeight: 38
            Layout.rightMargin: 12
            Layout.bottomMargin: 8
            padding: 10
            background: Rectangle { color: "#3f8fbd"; radius: 8 }
            contentItem: Label {
                text: aboutCloseButton.text
                color: "#ffffff"
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
            onClicked: aboutDialog.close()
        }
    }
}
