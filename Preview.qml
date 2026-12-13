import QtQuick
import QtQuick.Window
Window {
    id:win
    visible:true;title:"FunkPods · Preview";color:"#14181e"
    width:388;height:Math.min(view.implicitHeight+32,screen.height-90)
    minimumWidth:354
    property string phase:"day"
    function nextPhase(){phase=phase==="night"?"day":phase==="day"?"dusk":"night"}
    Timer {id:cycle;interval:8000;running:win.visible;repeat:true;onTriggered:win.nextPhase()}
    Shortcut {sequence:"Space";onActivated:{win.nextPhase();cycle.restart()}}
    Shortcut {sequence:"W";onActivated:view.finding=!view.finding}
    Timer {id:delay;interval:1150;onTriggered:{view.busy=false;view.request("linked")}}
    FunkPanel {
        id:view;scene:win.phase;anchors.fill:parent;anchors.margins:16
        de:Qt.locale().name.startsWith("de")
        cfg:({bt:true,selected:true,found:[],name:"AirPods Pro 3",connected:true,ctl:true,
            levels:[{level:97,ear:true},{level:14,ear:true},{level:80,charging:true}],
            data:{conversational_awareness:true,connected:true,noise_mode:1,supports_noise_control:true,supports_adaptive:true,supports_conversational_awareness:true,supports_one_bud_anc:true,ear_detection_behavior:0}})
        onRequest:cmd=>{
            const [action,value,arg]=cmd.split(":")
            const next=JSON.parse(JSON.stringify(cfg))
            if(action==="scan")next.found=[{name:"AirPods Pro 3",address:"DEMO 86"}]
            if(action==="pair"||action==="connect"){view.busy=true;delay.restart();return}
            if(action==="linked"){next.selected=true;next.connected=true;next.found=[]}
            if(action==="release")next.connected=false
            if(value==="noise")next.data.noise_mode=["off","anc","transparency","adaptive"].indexOf(arg)
            if(value==="ear")next.data.ear_detection_behavior=["one","both","off"].indexOf(arg)
            if(value==="ca")next.data.conversational_awareness=arg==="on"
            if(value==="onebud")next.data.one_bud_anc_mode=arg==="on"
            cfg=next
        }
    }
}
