import QtQuick

Flickable {
    id:p
    property var cfg:({})
    property bool motion:true
    property bool shown:true
    property string scene:""
    readonly property bool sleeping:!wizard&&!cfg.connected&&!busy
    property bool busy:false
    property color accent:"#efb573"
    property color ink:"#e2e1d9"
    property real unit:1
    property bool de:false
    property bool finding:false
    property bool ears:false
    property string confirmAddress:""
    readonly property var d:cfg.data||{}
    readonly property bool wizard:finding||!cfg.selected
    readonly property bool link:!!cfg.connected&&!!d.connected&&!!cfg.ctl
    readonly property bool battery:!!cfg.connected&&!cfg.stale&&(cfg.levels||[]).some(a=>a.level>=0)
    signal request(string cmd)
    function t(en,ger){return de?ger:en}
    function u(n){return Math.round(unit*n)}
    function send(cmd){if(!busy)request(cmd)}
    function reset(){finding=false;ears=false;contentY=0}
    onWizardChanged:contentY=0
    implicitHeight:stack.implicitHeight
    contentHeight:stack.implicitHeight;contentWidth:width;clip:true
    boundsBehavior:Flickable.StopAtBounds
    component Txt:Text {
        color:p.ink;font.family:"monospace";font.pixelSize:p.u(13)
        textFormat:Text.PlainText;elide:Text.ElideRight;verticalAlignment:Text.AlignVCenter
    }
    component Caption:Txt {width:p.width;color:Qt.alpha(p.ink,.65);font.pixelSize:p.u(11);wrapMode:Text.Wrap;elide:Text.ElideNone}
    component Rule:Rectangle {width:p.width;height:1;color:Qt.alpha(p.ink,.14)}
    component Heading:Txt {height:p.u(24);color:p.accent;font.pixelSize:p.u(11);font.letterSpacing:1.2}
    component Entry:Rectangle {
        id:e
        property string label:""
        property string detail:""
        property string rightText:""
        property bool toggle:false
        property bool checked:false
        signal hit()
        width:p.width;height:p.u(detail?49:32)
        color:mouse.containsMouse?Qt.alpha(p.ink,.065):"transparent"
        Column {
            anchors.verticalCenter:parent.verticalCenter;x:p.u(4);spacing:p.u(3)
            Txt {text:e.label;width:e.width-trailing.width-p.u(18);color:e.checked?p.accent:p.ink}
            Caption {visible:!!e.detail;text:e.detail;width:e.width-p.u(50)}
        }
        Txt {id:trailing;anchors.right:parent.right;anchors.rightMargin:p.u(4);anchors.verticalCenter:parent.verticalCenter;text:e.rightText;color:p.accent;font.pixelSize:p.u(12)}
        Rectangle {
            visible:e.toggle;anchors.right:parent.right;anchors.rightMargin:p.u(4);anchors.verticalCenter:parent.verticalCenter
            width:p.u(32);height:p.u(14);color:Qt.alpha(p.ink,.1);border.color:Qt.alpha(p.ink,.28)
            Rectangle {
                width:p.u(14);height:parent.height-4;y:2;x:e.checked?parent.width-width-2:2
                color:e.checked?p.accent:"#727e85"
                Behavior on x {enabled:p.motion;NumberAnimation{duration:120}}
                Rectangle {anchors.centerIn:parent;width:2;height:parent.height-4;color:"#303942"}
            }
        }
        MouseArea {id:mouse;anchors.fill:parent;hoverEnabled:true;cursorShape:Qt.PointingHandCursor;onClicked:if(!p.busy)e.hit()}
    }
    Column {
        id:stack;width:p.width;spacing:p.u(6)
        BerlinSky {width:p.width;height:p.u(62);active:p.shown;motion:p.motion;scene:p.scene}
        Item {
            width:p.width;height:p.u(41)
            PixelPods {anchors.verticalCenter:parent.verticalCenter;kind:p.d.is_headset?"max":"pair";pixel:p.u(2)}
            Column {
                x:p.u(45);anchors.verticalCenter:parent.verticalCenter;spacing:p.u(4)
                Txt {width:p.width-p.u(90);text:p.wizard?"FunkPods":p.cfg.name||"AirPods";font.pixelSize:p.u(16);font.bold:true}
                Row {
                    spacing:p.u(7)
                    Rectangle {
                        width:p.u(6);height:width;anchors.verticalCenter:parent.verticalCenter
                        color:p.busy?p.accent:p.cfg.connected?"#98c9a4":"#77818c"
                        SequentialAnimation on opacity {running:p.motion&&p.busy;loops:Animation.Infinite;NumberAnimation{to:.3;duration:350}NumberAnimation{to:1;duration:350}}
                        onColorChanged:opacity=1
                    }
                    Txt {font.pixelSize:p.u(10);font.letterSpacing:1.1;color:p.accent;text:"FUNKSTATION 86  /  "+(p.busy?p.t("WAIT","WARTEN"):p.wizard?"SETUP":p.cfg.connected?"BERLIN":"RUHE")}
                }
            }
            Row {
                visible:!p.sleeping;anchors.right:parent.right;anchors.verticalCenter:parent.verticalCenter
                height:p.u(17);spacing:p.u(3)
                Repeater {
                    model:3
                    Rectangle {
                        required property int index
                        anchors.bottom:parent.bottom;width:p.u(4);height:p.u(5+index*5)
                        color:p.cfg.connected||p.busy?p.accent:Qt.alpha(p.ink,.22)
                        SequentialAnimation on opacity {
                            running:p.busy&&p.motion;loops:Animation.Infinite
                            PauseAnimation {duration:index*100}
                            NumberAnimation {to:.15;duration:180}
                            NumberAnimation {to:1;duration:250}
                            PauseAnimation {duration:300-index*100}
                            onStopped:parent.opacity=1
                        }
                    }
                }
            }
            Item {
                visible:p.sleeping;anchors.right:parent.right;width:p.u(36);height:parent.height
                Repeater {
                    model:3
                    Txt {
                        required property int index
                        text:"z";color:p.accent;font.pixelSize:p.u(10+index*2);x:index*p.u(11);y:p.u(20-index*7)
                        SequentialAnimation on y {
                            running:p.sleeping&&p.motion;loops:Animation.Infinite
                            NumberAnimation {to:p.u(15-index*7);duration:850+index*90}
                            NumberAnimation {to:p.u(20-index*7);duration:850+index*90}
                        }
                    }
                }
            }
        }
        Caption {visible:!!p.cfg.msg;color:p.accent;text:({
            busFail:p.t("Bluetooth service unavailable. Check Omarchy Bluetooth.","Bluetooth-Dienst nicht erreichbar."),
            adapterFail:p.t("No Bluetooth adapter detected.","Kein Bluetooth-Adapter erkannt."),
            listFail:p.t("Cannot read paired devices. Try Find AirPods.","Geräteliste nicht verfügbar. Erneut suchen."),
            scanFail:p.t("Scan failed. Check Bluetooth and retry.","Suche fehlgeschlagen. Bluetooth prüfen."),
            pairFail:p.t("Pairing failed. Wait for a white flash, then retry.","Kopplung fehlgeschlagen. Weißes Blinken abwarten."),
            busyPhone:p.t("Disconnect on your iPhone, then retry.","Am iPhone trennen und erneut versuchen."),
            noneFound:p.t("No AirPods found. Wait for a white flash and retry.","Keine AirPods gefunden. Bei weißem Blinken erneut suchen."),
            released:p.t("Select AirPods in iPhone Control Center.","AirPods im Kontrollzentrum wählen."),
            noRoute:p.t("Audio unavailable. Reconnect your AirPods.","Kein Ton. AirPods neu verbinden.")
        })[p.cfg.msg]||p.t("Could not complete. Try again.","Bitte erneut versuchen.")}
        Column {
            visible:p.wizard;spacing:p.u(10)
            Rule {}
            Item {
                width:p.width;height:p.u(58)
                PixelPods {anchors.centerIn:parent;kind:"case";pixel:p.u(4);lamp:p.busy?"white":p.accent}
            }
            Heading {text:!p.cfg.bt?"01  BLUETOOTH":p.cfg.found?.length?p.t("02  PAIR","02  KOPPELN"):p.t("01  FIND AIRPODS","01  AIRPODS SUCHEN")}
            Caption {text:!p.cfg.bt?p.t("Turn on Bluetooth to start.","Bluetooth zum Starten aktivieren."):p.t("Open the case with both buds inside. Double-tap the front until the light flashes white.","Case mit beiden Hörern öffnen. Vorne zweimal tippen, bis die LED weiß blinkt.")}
            Entry {visible:!p.cfg.bt&&!["busFail","adapterFail"].includes(p.cfg.msg);label:p.t("Enable Bluetooth","Bluetooth aktivieren");rightText:"→";onHit:p.send("enable")}
            Repeater {
                model:p.cfg.bt?(p.cfg.found||[]):[]
                Entry {required property var modelData;label:modelData.name+" · "+modelData.address.slice(-5);rightText:modelData.confirm&&p.confirmAddress!==modelData.address?p.t("My AirPods?","Meine AirPods?"):modelData.paired?p.t("Connect","Verbinden"):p.t("Pair","Koppeln")
                    onHit:{if(modelData.confirm&&p.confirmAddress!==modelData.address){p.confirmAddress=modelData.address;return}
                    p.confirmAddress="";p.finding=false;p.send("pair:"+modelData.address)}}
            }
            Entry {visible:!!p.cfg.bt;label:p.busy?p.t("Searching…","Suche…"):p.t("Find AirPods","AirPods suchen");rightText:"→";onHit:p.send("scan")}
            Entry {visible:!p.cfg.bt;label:p.t("Retry","Erneut versuchen");onHit:p.send("read")}
            Entry {visible:!!p.cfg.selected;label:p.t("Cancel","Abbrechen");onHit:p.reset()}
        }
        Column {
            visible:!p.wizard;spacing:p.u(7)
            Column {
                visible:p.battery
                Heading {text:"01   /   BATTERIE"}
                Repeater {
                    model:p.cfg.levels||[]
                    Item {
                        id:cell;required property var modelData;required property int index
                        height:p.u(25);width:p.width
                        Txt {anchors.verticalCenter:parent.verticalCenter;text:p.cfg.levels.length===1?"AirPods":[p.t("Left","Links"),p.t("Right","Rechts"),"Case"][cell.index];font.pixelSize:p.u(12)}
                        readonly property int charge:Math.max(0,cell.modelData.level)
                        readonly property color tone:cell.charge<=15?"#ef9078":cell.modelData.charging?"#efb573":"#e7dcc1"
                        Item {
                            anchors.verticalCenter:parent.verticalCenter;x:p.u(57);width:p.width-p.u(170);height:p.u(16)
                            Row {
                                anchors.centerIn:parent;spacing:p.u(2)
                                Repeater {
                                    model:20
                                    Item {
                                        id:segment
                                        required property int index
                                        width:Math.floor((cell.width-p.u(170)-19*p.u(2))/20);height:p.u(14)
                                        readonly property bool lit:cell.charge>index*5
                                        readonly property bool pulse:p.motion&&p.battery&&!!cell.modelData.charging&&cell.charge<100&&index===Math.max(0,Math.ceil(cell.charge/5)-1)
                                        Rectangle {anchors.centerIn:parent;width:parent.width;height:p.u(6);color:segment.lit?cell.tone:Qt.alpha(p.ink,.14)}
                                        SequentialAnimation on opacity {
                                            running:segment.pulse;loops:Animation.Infinite
                                            NumberAnimation {to:.23;duration:720}
                                            NumberAnimation {to:1;duration:720}
                                        }
                                        onPulseChanged:if(!pulse)opacity=1
                                    }
                                }
                            }
                        }
                        Txt {x:p.width-p.u(104);anchors.verticalCenter:parent.verticalCenter;font.pixelSize:p.u(11);text:(cell.modelData.level<0?"—":cell.modelData.level+"%").padStart(4)+" "+(cell.modelData.charging?p.t("Charging","Lädt"):cell.modelData.ear?p.t("In ear","Im Ohr"):"")}
                    }
                }
            }
            Column {
                visible:p.link&&!!p.d.supports_noise_control
                Rule {}
                Heading {text:"02   /   EMPFANG"}
                Repeater {
                    model:[2,3,1,0].filter(n=>n===0?p.d.supports_noise_off:n===3?p.d.supports_adaptive:true)
                    Entry {required property int modelData;label:[p.t("Off","Aus"),p.t("Noise Cancellation","Geräuschunterdrückung"),p.t("Transparency","Transparenz"),p.t("Adaptive","Adaptiv")][modelData]
                        checked:p.d.noise_mode===modelData;rightText:checked?"◀":""
                        onHit:p.send("ctl:noise:"+["off","anc","transparency","adaptive"][modelData])}
                }
            }
            Column {
                visible:p.link
                Rule {}
                Entry {visible:!!p.d.supports_conversational_awareness;label:p.t("Conversation Awareness","Konversationserkennung");detail:p.t("Lower volume when you speak","Beim Sprechen leiser");toggle:true;checked:!!p.d.conversational_awareness;onHit:p.send("ctl:ca:"+(checked?"off":"on"))}
                Entry {visible:!!p.d.supports_one_bud_anc;label:p.t("One-Bud ANC","ANC mit einem Hörer");detail:p.t("Keep ANC on with one AirPod","ANC mit einem AirPod aktiv lassen");toggle:true;checked:!!p.d.one_bud_anc_mode;onHit:p.send("ctl:onebud:"+(checked?"off":"on"))}
                Rule {}
                Entry {label:p.t("Ear detection","Ohrerkennung");rightText:[p.t("One out","Einer raus"),p.t("Both out","Beide raus"),p.t("Off","Aus")][p.d.ear_detection_behavior]||"—";onHit:p.ears=!p.ears}
                Repeater {model:p.ears?[p.t("Pause with one out","Pause bei einem"),p.t("Pause with both out","Pause bei beiden"),p.t("Never pause","Nie pausieren")]:[]
                    Entry {required property string modelData;required property int index;label:modelData;checked:p.d.ear_detection_behavior===index;rightText:checked?"◀":"";onHit:{p.send("ctl:ear:"+["one","both","off"][index]);p.ears=false}}}
            }
            Column {
                visible:!!p.cfg.connected&&!p.link;spacing:p.u(6)
                Heading {text:p.t("03  AIRPODS CONTROLS","03  AIRPODS-STEUERUNG")}
                Caption {text:p.cfg.ctl?p.t("Waiting for AirPods data. Reconnect if needed.","Warte auf AirPods-Daten. Bei Bedarf neu verbinden."):p.t("For batteries and listening modes, review the optional LibrePods installation in Terminal.","Für Akkus und Hörmodi die LibrePods-Installation im Terminal prüfen.")}
                Entry {label:p.cfg.ctl?p.t("Check again","Neu prüfen"):p.t("Set up controls","Steuerung einrichten");rightText:"→";onHit:p.send(p.cfg.ctl?"read":"setup")}
            }
            Rule {}
            Entry {label:p.cfg.connected?p.t("Release for iPhone","Für iPhone freigeben"):p.t("Connect AirPods","AirPods verbinden");rightText:"→";onHit:p.send(p.cfg.connected?"release":"connect")}
            Entry {visible:!p.cfg.connected;label:p.t("Pair new AirPods","Neue AirPods koppeln");onHit:p.finding=true}
        }
    }
}
