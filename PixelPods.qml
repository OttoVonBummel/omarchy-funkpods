import QtQuick

Item {
    id: icon
    property int pixel: 2
    property string kind: "pair"
    property color ivory: "#eee6ce"
    property color shadow: "#89999e"
    property color lamp: "#eeb066"
    readonly property var budL: [
        ".####..",
        "###++#.",
        "###++##",
        "+#####.",
        ".##++..",
        ".##....",
        ".##....",
        ".##....",
        ".++...."
    ]
    readonly property var budR: budL.map(row=>row.split("").reverse().join(""))
    readonly property var rows: kind==="radio"?[
        ".........#..",
        ".......##...",
        ".....##.....",
        "############",
        "#....#.....#",
        "#.++.#.***.#",
        "#.++.#.....#",
        "#....#.#+*.#",
        "############",
        ".++......++."
    ]:kind==="left"?budL:kind==="right"?budR:kind==="case"?[
        ".#########.",
        "###########",
        "+++++++++++",
        "...........",
        "###########",
        "#####*#####",
        "###########",
        "+#########+",
        ".+++++++++."
    ]:kind==="max"?[
        "...#######...",
        "..##+++++##..",
        ".#+.......+#.",
        ".#.........#.",
        ".#.##...##.#.",
        "####+...+####",
        "####+...+####",
        "####+...+####",
        ".+++.....+++."
    ]:budL.map((row,i)=>row+".."+budR[i])
    implicitWidth:rows[0].length*pixel
    implicitHeight:rows.length*pixel
    Repeater {
        model:icon.rows.join("").split("")
        Rectangle {
            required property int index
            required property string modelData
            width:icon.pixel;height:width
            x:(index%icon.rows[0].length)*width
            y:Math.floor(index/icon.rows[0].length)*height
            visible:modelData!=="."
            color:modelData==="#"?icon.ivory:modelData==="+"?icon.shadow:icon.lamp
        }
    }
}
