pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    width: 1100
    height: 600
    minimumWidth: 760
    minimumHeight: 640
    visible: true
    title: "Khẩu phần dinh dưỡng"
    color: "#f4f7f5"

    // Supplied by QQmlApplicationEngine's root context, which qmllint cannot inspect.
    // qmllint disable unqualified
    property var controller: nutritionController
    // qmllint enable unqualified
    property bool nutritionCalculated: false
    property string dialogMessage: ""

    ListModel {
        id: selectedFoods
    }

    function selectedFoodIds() {
        const ids = []
        for (let i = 0; i < selectedFoods.count; ++i)
            ids.push(selectedFoods.get(i).foodId)
        return ids
    }

    function isFoodSelected(foodId) {
        for (let i = 0; i < selectedFoods.count; ++i) {
            if (selectedFoods.get(i).foodId === foodId)
                return true
        }
        return false
    }

    function showMessage(title, message) {
        messageDialog.title = title
        messageDialog.message = message
        messageDialog.open()
    }

    header: ToolBar {
        background: Rectangle { color: "#ffffff" }
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 28
            anchors.rightMargin: 28
            Label {
                text: "Khauphandinhduong"
                color: "#183b32"
                font.pixelSize: 21
                font.bold: true
                Layout.fillWidth: true
            }
            Button {
                text: "Giới thiệu"
                onClicked: aboutDialog.open()
            }
        }
    }

    ScrollView {
        anchors.fill: parent
        anchors.margins: 24
        contentWidth: availableWidth
        clip: true

        ColumnLayout {
            width: parent.width
            spacing: 20

            ColumnLayout {
                spacing: 5
                Label {
                    text: "Khẩu phần tối ưu"
                    font.pixelSize: 30
                    font.bold: true
                    color: "#183b32"
                }
                Label {
                    text: "Chọn món ăn và mục tiêu calo để xây dựng thực đơn phù hợp."
                    font.pixelSize: 15
                    color: "#65756f"
                    wrapMode: Text.Wrap
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: window.width >= 1000 ? 3 : 1
                columnSpacing: 18
                rowSpacing: 18

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 450
                    color: "#ffffff"
                    radius: 16
                    border.color: "#e1e9e4"
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 14
                        Label { text: "Mục tiêu dinh dưỡng"; font.pixelSize: 19; font.bold: true; color: "#183b32" }
                        Label { text: "Lượng calo mỗi ngày"; color: "#65756f"; font.pixelSize: 13 }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Tối thiểu"; color: "#65756f" }
                            SpinBox {
                                id: minimumCalories
                                from: 0
                                to: 999999
                                value: 2000
                                editable: true
                                Layout.fillWidth: true
                            }
                            Label { text: "kcal"; color: "#65756f" }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Tối đa"; color: "#65756f" }
                            SpinBox {
                                id: maximumCalories
                                from: 0
                                to: 999999
                                value: 2500
                                editable: true
                                Layout.fillWidth: true
                            }
                            Label { text: "kcal"; color: "#65756f" }
                        }
                        Button {
                            text: "Tính nhu cầu dinh dưỡng"
                            Layout.fillWidth: true
                            enabled: !window.nutritionCalculated
                            onClicked: {
                                window.controller.calculateNutrition(minimumCalories.value, maximumCalories.value)
                                window.nutritionCalculated = true
                            }
                        }
                        Button {
                            text: "Đặt lại calo"
                            Layout.fillWidth: true
                            enabled: window.nutritionCalculated
                            onClicked: {
                                minimumCalories.value = 2000
                                maximumCalories.value = 2500
                                window.nutritionCalculated = false
                            }
                        }
                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#e8eeea" }
                        Label { text: "Đạm"; font.bold: true; color: "#354b43" }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Tối thiểu"; color: "#65756f"; Layout.fillWidth: true }
                            Label { text: window.nutritionCalculated ? window.controller.proteinMinimum.toFixed(2) + " g" : "—"; color: "#183b32" }
                            Label { text: "Tối đa"; color: "#65756f" }
                            Label { text: window.nutritionCalculated ? window.controller.proteinMaximum.toFixed(2) + " g" : "—"; color: "#183b32" }
                        }
                        Label { text: "Chất béo"; font.bold: true; color: "#354b43" }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Tối thiểu"; color: "#65756f"; Layout.fillWidth: true }
                            Label { text: window.nutritionCalculated ? window.controller.lipidMinimum.toFixed(2) + " g" : "—"; color: "#183b32" }
                            Label { text: "Tối đa"; color: "#65756f" }
                            Label { text: window.nutritionCalculated ? window.controller.lipidMaximum.toFixed(2) + " g" : "—"; color: "#183b32" }
                        }
                        Label { text: "Tinh bột"; font.bold: true; color: "#354b43" }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Tối thiểu"; color: "#65756f"; Layout.fillWidth: true }
                            Label { text: window.nutritionCalculated ? window.controller.carbohydrateMinimum.toFixed(2) + " g" : "—"; color: "#183b32" }
                            Label { text: "Tối đa"; color: "#65756f" }
                            Label { text: window.nutritionCalculated ? window.controller.carbohydrateMaximum.toFixed(2) + " g" : "—"; color: "#183b32" }
                        }
                        Item { Layout.fillHeight: true }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 450
                    color: "#ffffff"
                    radius: 16
                    border.color: "#e1e9e4"
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 14
                        Label { text: "Món ăn"; font.pixelSize: 19; font.bold: true; color: "#183b32" }
                        Label { text: "Thêm món ăn có thể dùng trong thực đơn."; color: "#65756f"; wrapMode: Text.Wrap }
                        ComboBox {
                            id: foodPicker
                            Layout.fillWidth: true
                            textRole: "name"
                            model: window.controller.foodOptions
                            delegate: ItemDelegate {
                                id: foodOptionDelegate
                                required property int index
                                required property var modelData
                                width: foodPicker.width
                                text: foodOptionDelegate.modelData.name
                                enabled: !window.isFoodSelected(foodOptionDelegate.modelData.id)
                                highlighted: foodPicker.highlightedIndex === index
                                contentItem: Label {
                                    text: foodOptionDelegate.modelData.name
                                    color: foodOptionDelegate.enabled ? "#354b43" : "#899690"
                                    verticalAlignment: Text.AlignVCenter
                                }
                            }
                        }
                        Button {
                            text: "Thêm món"
                            Layout.fillWidth: true
                            onClicked: {
                                if (foodPicker.currentIndex < 0) {
                                    window.showMessage("Chưa chọn món", "Vui lòng chọn món ăn cần thêm.")
                                    return
                                }
                                const option = window.controller.foodOptions[foodPicker.currentIndex]
                                for (let i = 0; i < selectedFoods.count; ++i) {
                                    if (selectedFoods.get(i).foodId === option.id) {
                                        window.showMessage("Món đã có", "Món ăn này đã có trong danh sách.")
                                        return
                                    }
                                }
                                selectedFoods.append({ foodId: option.id, name: option.name })
                            }
                        }
                        ListView {
                            id: foodList
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            model: selectedFoods
                            clip: true
                            spacing: 8
                            delegate: Rectangle {
                                id: foodDelegate
                                required property int index
                                required property string name
                                width: foodList.width
                                height: 44
                                radius: 8
                                color: "#f4f7f5"
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 6
                                    Label { text: foodDelegate.name; color: "#354b43"; Layout.fillWidth: true; elide: Text.ElideRight }
                                    ToolButton {
                                        text: "×"
                                        onClicked: selectedFoods.remove(foodDelegate.index)
                                    }
                                }
                            }
                            Label {
                                anchors.centerIn: parent
                                visible: selectedFoods.count === 0
                                text: "Chưa có món ăn nào được chọn"
                                color: "#899690"
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 450
                    color: "#ffffff"
                    radius: 16
                    border.color: "#e1e9e4"
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 14
                        Label { text: "Thực đơn của bạn"; font.pixelSize: 19; font.bold: true; color: "#183b32" }
                        Label {
                            text: "Tìm phương án có chi phí thấp nhất đáp ứng mục tiêu dinh dưỡng."
                            color: "#65756f"
                            wrapMode: Text.Wrap
                            Layout.fillWidth: true
                        }
                        Item { Layout.fillHeight: true }
                        Button {
                            text: "Tìm phương án tối ưu"
                            Layout.fillWidth: true
                            Layout.preferredHeight: 54
                            enabled: window.nutritionCalculated
                            onClicked: window.controller.findOptimalPlan(
                                           minimumCalories.value,
                                           maximumCalories.value,
                                           window.selectedFoodIds())
                        }
                    }
                }
            }
        }
    }

    Dialog {
        id: messageDialog
        property string message: ""
        modal: true
        anchors.centerIn: parent
        width: Math.min(480, window.width - 48)
        padding: 20
        background: Rectangle {
            color: "#ffffff"
            radius: 12
            border.color: "#dce5df"
        }
        header: Label {
            leftPadding: 20
            rightPadding: 20
            topPadding: 18
            text: messageDialog.title
            color: "#183b32"
            font.pixelSize: 18
            font.bold: true
        }
        contentItem: Label {
            text: messageDialog.message
            color: "#354b43"
            wrapMode: Text.Wrap
            width: Math.min(420, window.width - 88)
        }
        footer: RowLayout {
            Button {
                id: messageCloseButton
                text: "Đóng"
                Layout.alignment: Qt.AlignRight
                Layout.preferredWidth: 88
                Layout.preferredHeight: 38
                Layout.rightMargin: 12
                Layout.bottomMargin: 8
                padding: 10
                background: Rectangle { color: "#24765a"; radius: 8 }
                contentItem: Label {
                    text: messageCloseButton.text
                    color: "#ffffff"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                onClicked: messageDialog.close()
            }
        }
    }

    About {
        id: aboutDialog
        anchors.centerIn: parent
    }

    Connections {
        target: window.controller
        function onResultReady(result) {
            window.showMessage("Thực đơn tối ưu", result)
        }
        function onErrorOccurred(message) {
            window.showMessage("Không tìm được thực đơn", message)
        }
    }
}
