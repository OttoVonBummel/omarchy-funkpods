import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
    id: root
    moduleName: "otto.funkpods"
    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight
    property bool popupOpen:false
    readonly property bool opened:popupOpen
    property var cfg:({})
    property string pending:""
    property string last:""
    readonly property string folder:Quickshell.env("HOME")+"/.config/omarchy/plugins/otto.funkpods/"
    readonly property int level:Math.min(...(cfg.levels||[]).slice(0,2).map(p=>p.level<0?101:p.level),101)
    function open(){popupOpen=true}
    function close(){popupOpen=false}
    function send(cmd){
        if(proc.running){if(!["tick","watch"].includes(cmd))pending=cmd;return}
        if(cmd==="setup"){root.bar.run("omarchy-launch-tui --title=FunkPods ~/.config/omarchy/plugins/otto.funkpods/setup");return}
        
        last=cmd
        proc.command=["python","-B",folder+"funkpods.py",cmd]
        proc.running=true
    }
    Component.onCompleted: send("read")
    onPopupOpenChanged: {if(!popupOpen)panel.reset();else if(!cfg.demo)send("read")}
    Process {
        id:proc
        stdout:SplitParser {onRead: line=>{
            const result=JSON.parse(line)
            root.cfg=result
        }}
        onExited:code=>{if(root.pending){const cmd=root.pending;root.pending="";Qt.callLater(()=>root.send(cmd))};if(code!==0)root.cfg=Object.assign({},root.cfg,{msg:"failed"})}
    }
    Timer {running:!root.cfg.demo && (root.popupOpen || !!root.cfg.connected || !!root.cfg.managed || !!root.cfg.armed || !!root.cfg.selected || !root.cfg.bt); interval:root.cfg.armed?1800:root.popupOpen?5000:30000;repeat:true;onTriggered:root.send(root.cfg.armed?"watch":"tick")}
    FileView {path:(Quickshell.env("XDG_STATE_HOME")||Quickshell.env("HOME")+"/.local/state")+"/librepods/status.json";watchChanges:true;printErrors:false;onFileChanged:if(!root.cfg.demo)root.send("tick")}
    WidgetButton {
        id:button;anchors.fill:parent;bar:root.bar
        text:" "
        fixedWidth:mark.implicitWidth+Style.space(14)
        PixelPods {
            id:mark;parent:root;anchors.centerIn:parent
            kind:"radio"
            lamp:root.cfg.connected?"#90d4a5":"#e8a563"
            pixel:button.height>=20?2:1
            ivory:button.foreground
            shadow:Qt.alpha(button.foreground,.55)
        }
        foreground:root.cfg.connected?(root.level<=15&&!root.cfg.stale?"#ff8879":Commons.Color.accent):Commons.Color.foreground
        tooltipText:"FunkPods · "+(root.cfg.name||"AirPods")
        onPressed:mouseButton=>{
            if(mouseButton===Qt.RightButton && root.cfg.selected && !root.cfg.demo)root.send(root.cfg.connected?"release":"connect")
            else root.popupOpen=!root.popupOpen
        }
    }
    PopupCard {
        id:popup;anchorItem:root;bar:root.bar;owner:root;open:root.popupOpen
        contentWidth:popup.fittedContentWidth(Style.space(356))
        contentHeight:popup.fittedContentHeight(Math.min(Style.space(610),panel.implicitHeight))
        FunkPanel {
            id:panel;shown:root.popupOpen;motion:root.popupOpen&&!Style.reduceMotion;anchors.fill:parent;cfg:root.cfg;busy:proc.running && !["read","tick","watch"].includes(root.last)
            accent:Commons.Color.accent;ink:Commons.Color.popups.text
            unit:Style.space(100)/100
            de:Commons.I18n.formatLocale.toString().startsWith("de")
            onRequest:cmd=>root.send(cmd)
        }
    }
}
