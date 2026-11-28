pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    width: 1200
    height: 700
    minimumWidth: 760
    minimumHeight: 200
    visible: true
    title: "Khẩu phần dinh dưỡng"
    color: "#fbf8f2"

    // Supplied by QQmlApplicationEngine's root context, which qmllint cannot inspect.
    // qmllint disable unqualified
    property var controller: nutritionController
    // qmllint enable unqualified
    property bool nutritionCalculated: false
    property string dialogMessage: ""
    property string foodSearchText: ""
    property var planTotals: null

    Component.onCompleted: {
        window.controller.calculateNutrition(minimumCalories.value, maximumCalories.value)
        window.nutritionCalculated = true
    }

    ListModel {
        id: selectedFoods
    }

    function selectedFoodOptions() {
        const foods = []
        for (let i = 0; i < selectedFoods.count; ++i) {
            const food = selectedFoods.get(i)
            foods.push({
                foodId: food.foodId,
                minimumQuantity: food.minimumQuantity,
                maximumQuantity: food.maximumQuantity
            })
        }
        return foods
    }

    function isFoodSelected(foodId) {
        for (let i = 0; i < selectedFoods.count; ++i) {
            if (selectedFoods.get(i).foodId === foodId)
                return true
        }
        return false
    }

    function removeSelectedFood(index) {
        const removedFoodId = selectedFoods.get(index).foodId
        selectedFoods.remove(index)
        foodSearchText = ""
        foodSearchField.text = ""
        Qt.callLater(function() {
            for (let i = 0; i < foodPicker.model.length; ++i) {
                if (foodPicker.model[i].id === removedFoodId) {
                    foodPicker.currentIndex = i
                    return
                }
            }
        })
    }

    function availableFoodOptions() {
        const searchText = window.foodSearchText.trim().toLocaleLowerCase()
        return window.controller.foodOptions.filter(option =>
            !window.isFoodSelected(option.id) &&
            option.name.toLocaleLowerCase().includes(searchText))
    }

    function showMessage(title, message, showNutritionChart) {
        messageDialog.title = title
        messageDialog.message = message
        messageDialog.showNutritionChart = showNutritionChart === true
        messageDialog.open()
    }

    component GreenButton: Button {
        id: greenButton
        background: Rectangle {
            implicitWidth: 100
            implicitHeight: 40
            radius: 8
            color: !greenButton.enabled ? "#a9cce0"
                   : greenButton.down ? "#174e70"
                   : greenButton.hovered ? "#5aa6d1" : "#3f8fbd"
            border.color: greenButton.visualFocus ? "#17384c" : "transparent"
            border.width: greenButton.visualFocus ? 2 : 0
            Behavior on color { ColorAnimation { duration: 120 } }
        }
        contentItem: Label {
            text: greenButton.text
            font: greenButton.font
            color: "#ffffff"
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }

    component QuantitySpinBox: SpinBox {
        id: quantitySpinBox
        property int controlWidth: 132
        property int decimalPlaces: 0
        property bool useGrouping: false
        Layout.preferredWidth: controlWidth
        Layout.minimumWidth: controlWidth
        Layout.maximumWidth: controlWidth
        Layout.preferredHeight: 40
        padding: 4
        rightPadding: 28
        textFromValue: function(value, locale) {
            if (quantitySpinBox.decimalPlaces === 0)
                return quantitySpinBox.useGrouping
                        ? Number(value).toLocaleString(Qt.locale("en_US"), 'f', 0)
                        : String(value)
            const divisor = Math.pow(10, quantitySpinBox.decimalPlaces)
            return (value / divisor).toFixed(quantitySpinBox.decimalPlaces)
        }
        valueFromText: function(text, locale) {
            if (quantitySpinBox.useGrouping)
                text = text.replace(/,/g, "")
            if (quantitySpinBox.decimalPlaces === 0)
                return Number(text)
            const divisor = Math.pow(10, quantitySpinBox.decimalPlaces)
            return Math.round(Number(text) * divisor)
        }
        background: Rectangle {
            radius: 6
            color: quantitySpinBox.activeFocus ? "#f3faff" : "#edf6fb"
            border.color: quantitySpinBox.activeFocus ? "#3f8fbd"
                         : quantitySpinBox.hovered ? "#8bbbd5" : "#c6dce9"
            border.width: quantitySpinBox.activeFocus ? 2 : 1
        }
        contentItem: TextInput {
            text: quantitySpinBox.displayText
            font: quantitySpinBox.font
            color: "#17384c"
            selectionColor: "#3f8fbd"
            selectedTextColor: "#ffffff"
            horizontalAlignment: Qt.AlignHCenter
            verticalAlignment: Qt.AlignVCenter
            readOnly: !quantitySpinBox.editable
            validator: quantitySpinBox.validator
            inputMethodHints: quantitySpinBox.inputMethodHints
            clip: true
        }
        up.indicator: Rectangle {
            x: quantitySpinBox.mirrored ? 2 : quantitySpinBox.width - width - 2
            y: 2
            width: 24
            height: (quantitySpinBox.height - 8) / 2
            radius: 6
            color: quantitySpinBox.up.pressed ? "#3f8fbd"
                   : quantitySpinBox.up.hovered ? "#cdeafa" : "#e5f3fa"
            Text {
                anchors.centerIn: parent
                text: "+"
                color: "#3f8fbd"
                font.bold: true
            }
        }
        down.indicator: Rectangle {
            x: quantitySpinBox.mirrored ? 2 : quantitySpinBox.width - width - 2
            y: quantitySpinBox.height / 2 + 2
            width: 24
            height: (quantitySpinBox.height - 8) / 2
            radius: 6
            color: quantitySpinBox.down.pressed ? "#3f8fbd"
                   : quantitySpinBox.down.hovered ? "#cdeafa" : "#e5f3fa"
            Text {
                anchors.centerIn: parent
                text: "−"
                color: "#3f8fbd"
                font.bold: true
            }
        }
    }

    component NutritionBar: ColumnLayout {
        id: nutritionBar
        property string label
        property real value
        property real targetMaximum
        property string unit
        property color barColor: "#5aa6d1"
        spacing: 4
        RowLayout {
            Layout.fillWidth: true
            Label {
                text: nutritionBar.label
                color: "#354d5d"
                Layout.fillWidth: true
            }
            Label {
                text: nutritionBar.value.toFixed(1) + " " + nutritionBar.unit
                      + (nutritionBar.targetMaximum > 0
                         ? " / " + nutritionBar.targetMaximum.toFixed(1) + " " + nutritionBar.unit
                         : "")
                color: "#17384c"
                font.bold: true
            }
        }
        Rectangle {
            id: nutritionBarTrack
            Layout.fillWidth: true
            Layout.preferredHeight: 10
            radius: 5
            color: "#e6f0f5"
            Rectangle {
                width: nutritionBar.targetMaximum > 0
                       ? nutritionBarTrack.width * Math.min(nutritionBar.value / nutritionBar.targetMaximum, 1)
                       : 0
                height: parent.height
                radius: parent.radius
                color: nutritionBar.barColor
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
                Item {
                    Layout.fillWidth: true
                    implicitHeight: Math.max(titleLabel.implicitHeight, aboutButton.implicitHeight)
                    Label {
                        id: titleLabel
                        text: "Khẩu phần tối ưu"
                        anchors.centerIn: parent
                        font.pixelSize: 30
                        font.bold: true
                        color: "#17384c"
                        horizontalAlignment: Text.AlignHCenter
                    }
                    GreenButton {
                        id: aboutButton
                        text: "Giới thiệu"
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked: aboutDialog.open()
                    }
                }
                Label {
                    text: "Chọn món ăn và mục tiêu calo để xây dựng thực đơn phù hợp."
                    Layout.fillWidth: true
                    font.pixelSize: 15
                    color: "#657985"
                    wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: window.width >= 1000 ? 3 : 1
                columnSpacing: 18
                rowSpacing: 18

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 560
                    color: "#ffffff"
                    radius: 16
                    border.color: "#dceaf2"
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 14
                        Label { text: "Mục tiêu dinh dưỡng"; font.pixelSize: 19; font.bold: true; color: "#17384c" }
                        Label { text: "Lượng calo mỗi ngày"; color: "#657985"; font.pixelSize: 13 }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Tối thiểu"; color: "#657985" }
                            Item { Layout.fillWidth: true }
                            QuantitySpinBox {
                                id: minimumCalories
                                from: 0
                                to: maximumCalories.value
                                value: 2000
                                editable: true
                                controlWidth: 150
                                useGrouping: true
                                onValueChanged: {
                                    window.nutritionCalculated = false
                                    if (maximumCalories.value < value)
                                        maximumCalories.value = value
                                }
                            }
                            Label { text: "kcal"; color: "#657985" }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Tối đa"; color: "#657985" }
                            Item { Layout.fillWidth: true }
                            QuantitySpinBox {
                                id: maximumCalories
                                from: minimumCalories.value
                                to: 999999
                                value: 2500
                                editable: true
                                controlWidth: 150
                                useGrouping: true
                                onValueChanged: {
                                    window.nutritionCalculated = false
                                    if (minimumCalories.value > value)
                                        minimumCalories.value = value
                                }
                            }
                            Label { text: "kcal"; color: "#657985" }
                        }
                        GreenButton {
                            text: "Đặt lại khẩu phần"
                            Layout.fillWidth: true
                            onClicked: {
                                window.controller.calculateNutrition(minimumCalories.value, maximumCalories.value)
                                window.nutritionCalculated = true
                            }
                        }
                        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: "#e5eef4" }
                        Label { text: "Đạm"; font.bold: true; color: "#354d5d" }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Tối thiểu"; color: "#657985"; Layout.fillWidth: true }
                            QuantitySpinBox {
                                id: proteinMinimum
                                decimalPlaces: 2
                                from: 0
                                to: 999999
                                value: Math.round(window.controller.proteinMinimum * 100)
                                editable: window.nutritionCalculated
                                controlWidth: 102
                                font.pixelSize: 12
                                validator: DoubleValidator {
                                    bottom: 0
                                    top: 9999.99
                                    decimals: 2
                                    notation: DoubleValidator.StandardNotation
                                    locale: "C"
                                }
                                onValueModified: window.controller.setProteinMinimum(proteinMinimum.value / 100)
                            }
                            Label { text: "g"; color: "#657985" }
                            Label { text: "Tối đa"; color: "#657985" }
                            QuantitySpinBox {
                                id: proteinMaximum
                                decimalPlaces: 2
                                from: 0
                                to: 999999
                                value: Math.round(window.controller.proteinMaximum * 100)
                                editable: window.nutritionCalculated
                                controlWidth: 102
                                font.pixelSize: 12
                                validator: DoubleValidator {
                                    bottom: 0
                                    top: 9999.99
                                    decimals: 2
                                    notation: DoubleValidator.StandardNotation
                                    locale: "C"
                                }
                                onValueModified: window.controller.setProteinMaximum(proteinMaximum.value / 100)
                            }
                            Label { text: "g"; color: "#657985" }
                        }
                        Label { text: "Chất béo"; font.bold: true; color: "#354d5d" }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Tối thiểu"; color: "#657985"; Layout.fillWidth: true }
                            QuantitySpinBox {
                                id: lipidMinimum
                                decimalPlaces: 2
                                from: 0
                                to: 999999
                                value: Math.round(window.controller.lipidMinimum * 100)
                                editable: window.nutritionCalculated
                                controlWidth: 102
                                font.pixelSize: 12
                                validator: DoubleValidator {
                                    bottom: 0
                                    top: 9999.99
                                    decimals: 2
                                    notation: DoubleValidator.StandardNotation
                                    locale: "C"
                                }
                                onValueModified: window.controller.setLipidMinimum(lipidMinimum.value / 100)
                            }
                            Label { text: "g"; color: "#657985" }
                            Label { text: "Tối đa"; color: "#657985" }
                            QuantitySpinBox {
                                id: lipidMaximum
                                decimalPlaces: 2
                                from: 0
                                to: 999999
                                value: Math.round(window.controller.lipidMaximum * 100)
                                editable: window.nutritionCalculated
                                controlWidth: 102
                                font.pixelSize: 12
                                validator: DoubleValidator {
                                    bottom: 0
                                    top: 9999.99
                                    decimals: 2
                                    notation: DoubleValidator.StandardNotation
                                    locale: "C"
                                }
                                onValueModified: window.controller.setLipidMaximum(lipidMaximum.value / 100)
                            }
                            Label { text: "g"; color: "#657985" }
                        }
                        Label { text: "Tinh bột"; font.bold: true; color: "#354d5d" }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: "Tối thiểu"; color: "#657985"; Layout.fillWidth: true }
                            QuantitySpinBox {
                                id: carbohydrateMinimum
                                decimalPlaces: 2
                                from: 0
                                to: 999999
                                value: Math.round(window.controller.carbohydrateMinimum * 100)
                                editable: window.nutritionCalculated
                                controlWidth: 102
                                font.pixelSize: 12
                                validator: DoubleValidator {
                                    bottom: 0
                                    top: 9999.99
                                    decimals: 2
                                    notation: DoubleValidator.StandardNotation
                                    locale: "C"
                                }
                                onValueModified: window.controller.setCarbohydrateMinimum(carbohydrateMinimum.value / 100)
                            }
                            Label { text: "g"; color: "#657985" }
                            Label { text: "Tối đa"; color: "#657985" }
                            QuantitySpinBox {
                                id: carbohydrateMaximum
                                decimalPlaces: 2
                                from: 0
                                to: 999999
                                value: Math.round(window.controller.carbohydrateMaximum * 100)
                                editable: window.nutritionCalculated
                                controlWidth: 102
                                font.pixelSize: 12
                                validator: DoubleValidator {
                                    bottom: 0
                                    top: 9999.99
                                    decimals: 2
                                    notation: DoubleValidator.StandardNotation
                                    locale: "C"
                                }
                                onValueModified: window.controller.setCarbohydrateMaximum(carbohydrateMaximum.value / 100)
                            }
                            Label { text: "g"; color: "#657985" }
                        }
                        Item { Layout.fillHeight: true }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 560
                    color: "#ffffff"
                    radius: 16
                    border.color: "#dceaf2"
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 14
                        Label { text: "Món ăn"; font.pixelSize: 19; font.bold: true; color: "#17384c" }
                        Label { text: "Thêm món ăn có thể dùng trong thực đơn."; color: "#657985"; wrapMode: Text.Wrap }
                        ComboBox {
                            id: foodPicker
                            Layout.fillWidth: true
                            textRole: "name"
                            model: window.availableFoodOptions()
                            padding: 8
                            rightPadding: 40
                            background: Rectangle {
                                radius: 8
                                color: foodPicker.pressed ? "#d9effa"
                                       : foodPicker.hovered ? "#e5f3fa" : "#edf6fb"
                                border.color: foodPicker.activeFocus ? "#3f8fbd"
                                             : foodPicker.hovered ? "#8bbbd5" : "#c6dce9"
                                border.width: foodPicker.activeFocus ? 2 : 1
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }
                            contentItem: Label {
                                leftPadding: 4
                                rightPadding: 4
                                text: foodPicker.displayText
                                color: "#354d5d"
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                            }
                            indicator: Rectangle {
                                x: foodPicker.mirrored ? 4 : foodPicker.width - width - 4
                                y: (foodPicker.height - height) / 2
                                width: 30
                                height: foodPicker.height - 8
                                radius: 6
                                color: foodPicker.pressed ? "#3f8fbd"
                                       : foodPicker.hovered ? "#cdeafa" : "#e5f3fa"
                                Text {
                                    anchors.centerIn: parent
                                    text: "▾"
                                    color: foodPicker.pressed ? "#ffffff" : "#3f8fbd"
                                    font.pixelSize: 16
                                    font.bold: true
                                }
                            }
                            popup.background: Rectangle {
                                color: "#ffffff"
                                radius: 8
                                border.color: "#b7d5e7"
                            }
                            popup.height: Math.max(112, Math.min(300, 64 + foodPicker.count * 40))
                            popup.onOpened: window.foodSearchText = ""
                            popup.contentItem: ColumnLayout {
                                spacing: 8
                                TextField {
                                    Layout.fillWidth: true
                                    Layout.margins: 8
                                    id: foodSearchField
                                    placeholderText: "Tìm món ăn..."
                                    color: "#17384c"
                                    selectionColor: "#3f8fbd"
                                    selectedTextColor: "#ffffff"
                                    onTextChanged: window.foodSearchText = text
                                    background: Rectangle {
                                        radius: 6
                                        color: "#edf6fb"
                                        border.color: parent.activeFocus ? "#3f8fbd" : "#c6dce9"
                                    }
                                }
                                ListView {
                                    id: foodOptionsList
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    clip: true
                                    model: foodPicker.delegateModel
                                    currentIndex: foodPicker.highlightedIndex
                                    delegate: foodPicker.delegate
                                    ScrollBar.vertical: ScrollBar {}
                                    Label {
                                        anchors.centerIn: parent
                                        visible: foodPicker.count === 0
                                        text: "Không tìm thấy món ăn"
                                        color: "#657985"
                                    }
                                }
                            }
                            delegate: ItemDelegate {
                                id: foodOptionDelegate
                                required property int index
                                required property var modelData
                                width: foodPicker.width
                                text: foodOptionDelegate.modelData.name
                                highlighted: foodPicker.highlightedIndex === index
                                background: Rectangle {
                                    radius: 6
                                    color: foodOptionDelegate.pressed ? "#3f8fbd"
                                           : foodOptionDelegate.highlighted ? "#3f8fbd"
                                           : foodOptionDelegate.hovered ? "#e5f3fa" : "#ffffff"
                                    Behavior on color { ColorAnimation { duration: 100 } }
                                }
                                contentItem: Label {
                                    text: foodOptionDelegate.modelData.name
                                    color: foodOptionDelegate.highlighted || foodOptionDelegate.pressed
                                           ? "#ffffff" : "#17384c"
                                    verticalAlignment: Text.AlignVCenter
                                    elide: Text.ElideRight
                                }
                                onClicked: {
                                    foodPicker.currentIndex = index
                                    foodPicker.popup.close()
                                }
                            }
                        }
                        GreenButton {
                            text: "Thêm món"
                            Layout.fillWidth: true
                            onClicked: {
                                if (foodPicker.currentIndex < 0) {
                                    window.showMessage("Chưa chọn món", "Vui lòng chọn món ăn cần thêm.")
                                    return
                                }
                                const option = foodPicker.model[foodPicker.currentIndex]
                                for (let i = 0; i < selectedFoods.count; ++i) {
                                    if (selectedFoods.get(i).foodId === option.id) {
                                        window.showMessage("Món đã có", "Món ăn này đã có trong danh sách.")
                                        return
                                    }
                                }
                                foodList.scrollToEndAfterAppend = true
                                selectedFoods.append({
                                    foodId: option.id,
                                    name: option.name,
                                    minimumQuantity: 0,
                                    maximumQuantity: 2
                                })
                                foodPicker.currentIndex = -1
                            }
                        }
                        ListView {
                            id: foodList
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            model: selectedFoods
                            clip: true
                            spacing: 8
                            ScrollBar.vertical: ScrollBar {
                                policy: ScrollBar.AsNeeded
                            }
                            property bool scrollToEndAfterAppend: false
                            NumberAnimation {
                                id: scrollToNewest
                                target: foodList
                                property: "contentY"
                                duration: 280
                                easing.type: Easing.OutCubic
                            }
                            onContentHeightChanged: {
                                if (!scrollToEndAfterAppend)
                                    return
                                scrollToEndAfterAppend = false
                                Qt.callLater(function() {
                                    scrollToNewest.to = Math.max(0, foodList.contentHeight - foodList.height)
                                    scrollToNewest.restart()
                                })
                            }
                            add: Transition {
                                ParallelAnimation {
                                    NumberAnimation {
                                        properties: "opacity,scale"
                                        from: 0
                                        to: 1
                                        duration: 180
                                        easing.type: Easing.OutCubic
                                    }
                                }
                            }
                            remove: Transition {
                                ParallelAnimation {
                                    NumberAnimation {
                                        properties: "opacity,scale"
                                        to: 0
                                        duration: 160
                                        easing.type: Easing.InCubic
                                    }
                                }
                            }
                            displaced: Transition {
                                NumberAnimation {
                                    properties: "y"
                                    duration: 180
                                    easing.type: Easing.OutCubic
                                }
                            }
                            delegate: Rectangle {
                                id: foodDelegate
                                required property int index
                                required property string name
                                required property int minimumQuantity
                                required property int maximumQuantity
                                width: foodList.width
                                height: 82
                                opacity: 1
                                scale: 1
                                radius: 8
                                color: "#f2f8fc"
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 6
                                    spacing: 2
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8
                                        Label {
                                            text: foodDelegate.name
                                            color: "#354d5d"
                                            font.pixelSize: 16
                                            leftPadding: 4
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                        }
                                        ToolButton {
                                            id: removeFoodButton
                                            text: "×"
                                            padding: 2
                                            implicitWidth: 30
                                            implicitHeight: 30
                                            contentItem: Text {
                                                text: removeFoodButton.text
                                                color: removeFoodButton.down ? "#174e70"
                                                       : removeFoodButton.hovered ? "#5aa6d1" : "#3f8fbd"
                                                font.pixelSize: 20
                                                font.bold: true
                                                horizontalAlignment: Text.AlignHCenter
                                                verticalAlignment: Text.AlignVCenter
                                            }
                                            background: Rectangle {
                                                radius: 8
                                                color: removeFoodButton.down ? "#cdeafa"
                                                       : removeFoodButton.hovered ? "#e5f3fa" : "transparent"
                                                Behavior on color { ColorAnimation { duration: 120 } }
                                            }
                                            onClicked: window.removeSelectedFood(foodDelegate.index)
                                        }
                                    }
                                    RowLayout {
                                        Layout.alignment: Qt.AlignRight
                                        spacing: 10
                                        Label {
                                            text: "Min"
                                            color: "#657985"
                                            Layout.preferredWidth: 32
                                        }
                                        QuantitySpinBox {
                                            from: 0
                                            to: 99
                                            value: foodDelegate.minimumQuantity
                                            editable: true
                                            controlWidth: 78
                                            Layout.preferredHeight: 34
                                            font.pixelSize: 12
                                            onValueModified: {
                                                selectedFoods.setProperty(foodDelegate.index, "minimumQuantity", value)
                                                if (value > foodDelegate.maximumQuantity)
                                                    selectedFoods.setProperty(foodDelegate.index, "maximumQuantity", value)
                                            }
                                        }
                                        Label {
                                            text: "Max"
                                            color: "#657985"
                                            Layout.preferredWidth: 32
                                        }
                                        QuantitySpinBox {
                                            from: foodDelegate.minimumQuantity
                                            to: 99
                                            value: foodDelegate.maximumQuantity
                                            editable: true
                                            controlWidth: 78
                                            Layout.preferredHeight: 34
                                            font.pixelSize: 12
                                            onValueModified: selectedFoods.setProperty(
                                                                 foodDelegate.index, "maximumQuantity", value)
                                        }
                                    }
                                }
                            }
                            Label {
                                anchors.centerIn: parent
                                visible: selectedFoods.count === 0
                                text: "Chưa có món ăn nào được chọn"
                                color: "#8999a3"
                                font.pixelSize: 16
                            }
                        }

                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 560
                    color: "#ffffff"
                    radius: 16
                    border.color: "#dceaf2"
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 20
                        spacing: 14
                        Label { text: "Thực đơn của bạn"; font.pixelSize: 19; font.bold: true; color: "#17384c" }
                        Label {
                            text: "Tìm phương án có chi phí thấp nhất đáp ứng mục tiêu dinh dưỡng."
                            color: "#657985"
                            wrapMode: Text.Wrap
                            Layout.fillWidth: true
                        }
                        Item { Layout.fillHeight: true }
                        GreenButton {
                            text: "Tìm phương án tối ưu"
                            Layout.fillWidth: true
                            Layout.preferredHeight: 54
                            onClicked: window.controller.findOptimalPlan(
                                           minimumCalories.value,
                                           maximumCalories.value,
                                           window.selectedFoodOptions())
                        }
                    }
                }
            }
        }
    }

    Dialog {
        id: messageDialog
        property string message: ""
        property double targetKcalMaximum: 0
        property bool showNutritionChart: false
        property string costMarker: "\n\nChi phí: "
        property int costMarkerIndex: message.indexOf(costMarker)
        property string costText: costMarkerIndex >= 0
                                  ? message.substring(costMarkerIndex + costMarker.length).trim()
                                  : ""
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
        anchors.centerIn: parent
        width: Math.min(560, window.width - 48)
        height: Math.min(Math.max(messageDialog.showNutritionChart ? 450 : 150,
                                  messageDialog.implicitHeight), window.height - 48)
        padding: 20
        spacing: 2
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
            leftPadding: 16
            rightPadding: 16
            topPadding: 10
            bottomPadding: 4
            text: messageDialog.title
            color: "#17384c"
            font.pixelSize: 18
            font.bold: true
        }
        contentItem: ScrollView {
            clip: true
            contentWidth: availableWidth
            ColumnLayout {
                width: parent.width
                spacing: 8
                Label {
                    Layout.fillWidth: true
                    text: messageDialog.costText !== ""
                          ? messageDialog.message.substring(0, messageDialog.costMarkerIndex)
                          : messageDialog.message
                    color: "#354d5d"
                    wrapMode: Text.Wrap
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 48
                    visible: messageDialog.showNutritionChart && messageDialog.costText !== ""
                    radius: 8
                    color: "#eaf7ed"
                    border.color: "#9bcfa5"
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        Label {
                            text: "Chi phí"
                            color: "#276738"
                            font.pixelSize: 16
                            font.bold: true
                            Layout.fillWidth: true
                        }
                        Label {
                            text: messageDialog.costText
                            color: "#1f6b35"
                            font.pixelSize: 17
                            font.bold: true
                        }
                    }
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    visible: messageDialog.showNutritionChart && window.planTotals !== null
                    color: "#dceaf2"
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    visible: messageDialog.showNutritionChart && window.planTotals !== null
                    Label {
                        text: "Biểu đồ dinh dưỡng"
                        font.pixelSize: 16
                        font.bold: true
                        color: "#17384c"
                    }
                    Label {
                        text: "Thanh biểu thị tỷ lệ so với ngưỡng tối đa."
                        color: "#657985"
                        font.pixelSize: 12
                    }
                    NutritionBar {
                        Layout.fillWidth: true
                        label: "Năng lượng"
                        value: window.planTotals ? window.planTotals.kcal : 0
                        targetMaximum: messageDialog.targetKcalMaximum
                        unit: "kcal"
                        barColor: "#3b82f6"
                    }
                    NutritionBar {
                        Layout.fillWidth: true
                        label: "Đạm"
                        value: window.planTotals ? window.planTotals.protein : 0
                        targetMaximum: window.controller.proteinMaximum
                        unit: "g"
                        barColor: "#8b5cf6"
                    }
                    NutritionBar {
                        Layout.fillWidth: true
                        label: "Chất béo"
                        value: window.planTotals ? window.planTotals.lipid : 0
                        targetMaximum: window.controller.lipidMaximum
                        unit: "g"
                        barColor: "#f59e0b"
                    }
                    NutritionBar {
                        Layout.fillWidth: true
                        label: "Tinh bột"
                        value: window.planTotals ? window.planTotals.carbohydrate : 0
                        targetMaximum: window.controller.carbohydrateMaximum
                        unit: "g"
                        barColor: "#14b8a6"
                    }
                }
            }
        }
        footer: RowLayout {
            GreenButton {
                id: messageCloseButton
                text: "Đóng"
                Layout.alignment: Qt.AlignRight
                Layout.preferredWidth: 88
                Layout.preferredHeight: 38
                Layout.rightMargin: 12
                Layout.bottomMargin: 8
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
        function onResultReady(result, kcal, protein, lipid, carbohydrate) {
            window.planTotals = {
                kcal: kcal,
                protein: protein,
                lipid: lipid,
                carbohydrate: carbohydrate
            }
            messageDialog.targetKcalMaximum = maximumCalories.value
            Qt.callLater(function() {
                window.showMessage("Thực đơn tối ưu", result, true)
            })
        }
        function onErrorOccurred(message) {
            window.planTotals = null
            Qt.callLater(function() {
                window.showMessage("Không tìm được thực đơn", message)
            })
        }
    }
}
