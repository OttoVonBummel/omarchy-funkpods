import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Io

ShellRoot {
    id:root
    readonly property string folder:Quickshell.env("HOME")+"/.config/omarchy/plugins/otto.funkpods/"
    property var status:({})
    property string action:""
    property string pending:""
    function send(cmd) {
        if (cmd==="setup") {
            Quickshell.execDetached(["omarchy-launch-tui","--title=FunkPods",folder+"setup"])
            return
        }
        if (worker.running) {
            if(cmd!=="tick")pending=cmd
            return
        }
        action=cmd
        worker.command=cmd==="enable"?["omarchy-bluetooth","on"]:["python","-B",folder+"funkpods.py",cmd]
        worker.running=true
    }
    Process {
        id:worker
        stdout:SplitParser {onRead:line=>{if(root.action!=="enable")root.status=JSON.parse(line)}}
        onExited:code=>{
            if(code!==0)root.status=Object.assign({},root.status,{msg:"failed"})
            const next=root.pending||(root.action==="enable"?"read":"")
            root.pending=""
            if(next)Qt.callLater(()=>root.send(next))
        }
    }
    Component.onCompleted:send("read")
    Timer {running:true;interval:5000;repeat:true;onTriggered:root.send("tick")}
    Window {
        flags: Qt.Dialog | Qt.WindowTitleHint | Qt.WindowCloseButtonHint
        visible:true
        title:"FunkPods · Berlin 86"
        color:"#14181e"
        width:388;minimumWidth:354
        height:Math.min(panel.implicitHeight+32,screen.height-90)
        minimumHeight:160
        onClosing:Qt.quit()
        FunkPanel {
            id:panel
            anchors.fill:parent;anchors.margins:16
            de:Qt.locale().name.startsWith("de")
            cfg:root.status
            busy:worker.running&&root.action!=="tick"
            onRequest:cmd=>root.send(cmd)
        }
    }
}
