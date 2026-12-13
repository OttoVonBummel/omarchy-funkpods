import QtQuick

Item {
    id: sky
    clip:true
    property bool active:true
    property bool motion:true
    property real sun:0
    property int month:1
    property string scene:""
    readonly property bool night:scene?scene==="night":sun < -6
    readonly property bool dusk:scene?scene==="dusk":!night && sun < 5
    readonly property bool winter:month===12||month<=2
    readonly property real scaleX:width/356
    // Approximate solar elevation at Alexanderplatz. UTC avoids laptop zone and DST changes.
    function elevation(now) {
        const rad=Math.PI/180
        const jan=Date.UTC(now.getUTCFullYear(),0,1)
        const days=(now.getTime()-jan)/86400000
        const g=2*Math.PI*(days-.5)/365
        const eq=229.18*(.000075+.001868*Math.cos(g)-.032077*Math.sin(g)-.014615*Math.cos(2*g)-.040849*Math.sin(2*g))
        const dec=.006918-.399912*Math.cos(g)+.070257*Math.sin(g)-.006758*Math.cos(2*g)+.000907*Math.sin(2*g)-.002697*Math.cos(3*g)+.00148*Math.sin(3*g)
        const ha=(360*(days%1)+eq/4+13.41-180)*rad
        const lat=52.52*rad
        return Math.asin(Math.sin(lat)*Math.sin(dec)+Math.cos(lat)*Math.cos(dec)*Math.cos(ha))/rad
    }
    function updateTime(){
        const now=new Date()
        sun=elevation(now)
        month=new Date(now.getTime()+3600000).getUTCMonth()+1
    }
    Timer {interval:60000;running:sky.active;triggeredOnStart:true;repeat:true;onTriggered:sky.updateTime()}
    Canvas {
        id:city
        anchors.fill:parent
        antialiasing:false
        onPaint:{
            const c=getContext("2d")
            c.reset()
            function box(x,y,w,h,col){
                c.fillStyle=col
                const a=Math.round(x*width/356), b=Math.round(y*height/62)
                c.fillRect(a,b,Math.round((x+w)*width/356)-a,Math.round((y+h)*height/62)-b)
            }
            const dark="#101922",mid=sky.night?"#233344":"#344657",far=sky.night?"#384958":"#536778"
            const bands=sky.night?["#142333","#1b2d40","#263b50","#34495b"]:sky.dusk?["#524862","#96676b","#c68970","#efb37c"]:["#718da3","#86a1b5","#99b3c4","#b1c4cd"]
            for(let i=0;i<4;i++)box(0,i*9,356,34,bands[i])
            if(sky.night){
                for(let j=1;j<28;j++)box(j*79%356,2+j*17%19,1,1,"#93adbf")
                box(43,6,5,9,"#f6e5c2");box(41,8,9,5,"#f6e5c2")
                box(45,5,6,7,bands[0])
            }else{
                box(42,7,10,6,"#f6d6aa");box(44,5,6,10,"#f6d6aa")
                box(24,13,34,1,bands[2]);box(107,8,31,1,bands[2]);box(120,7,13,1,bands[2])
            }
            for(let j=0;j<53;j++)box(j*7,23+j*11%8,8,19,far)
            // Alexanderplatz, with the stepped sphere and observation band.
            box(244,2,1,33,dark);box(243,11,3,23,dark);box(242,25,5,10,dark)
            box(241,12,7,9,dark);box(239,14,11,5,dark);box(238,16,13,2,dark)
            box(240,15,8,1,"#8594a0");box(240,17,9,1,"#df9d63")
            for(let x=241;x<=248;x+=3)box(x,17,1,1,dark)
            box(208,15,15,20,mid);box(209,14,13,1,dark)
            for(let y=17;y<29;y+=3)box(209,y,13,1,far)
            // Cathedral dome and flanking cupolas.
            box(132,24,30,12,mid);box(139,20,16,7,mid);box(141,17,12,4,mid)
            box(144,15,6,3,mid);box(146,11,2,5,mid)
            for(let x of [132,157]){box(x,20,5,8,mid);box(x+2,16,1,5,mid)}
            for(let i=0;i<23;i++){
                const x=i*16-4,y=26+(i*13%9)
                box(x,y,16,18,i%3?dark:mid)
                if(i%3){box(x+2,y-2,12,2,dark);box(x+4,y-5,2,4,dark)}
                if(i%5===1){box(x+11,y-10,1,10,dark);box(x+7,y-8,9,1,dark);box(x+9,y-6,6,1,dark)}
                if(sky.winter)box(x+2,y-(i%3?2:0),12,1,"#8496a5")
                for(let j=0;j<3;j++)for(let k=0;k<3;k++){
                    const lit=(sky.night||sky.dusk)&&((i*13+j*7+k*11)%17<4)
                    box(x+3+j*4,y+2+k*4,2,2,lit?(j?"#e4af76":"#b98a64"):"#2c3944")
                }
            }
            // Apartment foundations, then the strip behind the Wall.
            box(0,42,356,20,dark)
            box(0,46,356,6,sky.night?"#273643":"#52606b")
            box(0,48,356,1,"#748087")
            const concrete=sky.night?"#384550":sky.dusk?"#736568":"#78858a"
            const rim=sky.winter?"#c2cdd0":"#929ea1"
            // Square watchtower with an overhanging cabin and a dim lit room.
            box(73,29,9,23,"#141d27");box(74,30,5,21,"#485561")
            for(let y=33;y<51;y+=5)box(74,y,5,1,"#35414c")
            box(69,21,17,10,"#111a23");box(68,20,19,2,"#0b141d")
            box(73,18,10,2,dark);box(76,14,1,6,dark);box(80,16,3,3,dark)
            if(sky.winter)box(68,19,19,1,rim)
            for(let i=0;i<4;i++)box(70+i*4,23,3,4,i===3?"#46515c":sky.night||sky.dusk?"#e7ad68":"#8da3ae")
            box(69,28,16,1,"#58616a")
            for(let x of [19,115,189,292,343]){
                box(x,34,2,18,"#111b25");box(x,33,7,1,dark);box(x+4,34,5,2,dark)
                if(sky.dusk||sky.night){
                    for(let k=0;k<6;k++)box(x+4-k,36+k*2,4+2*k,2,"rgba(244,177,95,0.13)")
                    box(x+4,35,5,1,"#ffda88");box(x+1,47,12,1,"#c69662")
                }
            }
            box(0,51,356,11,concrete)
            for(let x=2;x<356;x+=13){
                box(x,52,1,10,"#303d46")
                box(x+1,52,1,10,"rgba(255,255,255,0.1)")
                box(x+4,54+(x%4),3,1,"rgba(0,0,0,0.12)")
            }
            box(0,50,356,1,rim);box(0,51,356,1,dark)
            // Faded paint on the western face.
            for(let x of [11,33,128,142,266,308]){
                const paint=x%2?"#ab7260":"#709795"
                for(let j=0;j<16;j++)box(x+j,54+Math.floor(1.6*Math.sin(j*.9)),1,2+j%3,paint)
            }
            box(0,60,356,2,dark)
        }
    }
    onNightChanged:city.requestPaint()
    onDuskChanged:city.requestPaint()
    onWinterChanged:city.requestPaint()
    Rectangle {
        x:Math.round(243*sky.scaleX);y:1;width:3;height:2;color:"#ff6256"
        SequentialAnimation on opacity {
            running:sky.active&&sky.motion;loops:Animation.Infinite
            NumberAnimation {to:1;duration:160}
            PauseAnimation {duration:320}
            NumberAnimation {to:.25;duration:330}
            PauseAnimation {duration:2350}
        }
    }
    Repeater {
        model:sky.winter?22:0
        Rectangle {
            required property int index
            x:Math.round((index*97+19)%356*sky.scaleX);y:Math.floor(((drift+index*.618)%1)*sky.height)
            width:index%4?1:2;height:width;color:"#c3d5de";opacity:.7
            property real drift:0
            NumberAnimation on drift {running:sky.active&&sky.motion;loops:Animation.Infinite;from:0;to:1;duration:4100+index%6*650}
        }
    }
}
