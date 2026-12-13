import unittest
from unittest.mock import patch
import funkpods as fp

class Tests(unittest.TestCase):
    def test_idle(self):
        c={}
        for t,b,expected in [(1,False,False),(89,False,False),(90,True,False),(91,False,False),(180,None,False),(181,False,False),(271,False,True)]:
            self.assertEqual(fp.idle_due(c,b,t),expected)
        for policy in [1,2]:
            self.assertFalse(fp.idle_due({'policy':policy,'idle':1},False,200))

    def test_models(self):
        for i in range(len(fp.MODELS)):
            data=fp.demo(i)
            self.assertEqual(len(fp.levels(data)),1 if i in (8,9) else 3)
        self.assertNotIn('noise:off',fp.permitted(fp.demo(7)))
        self.assertNotIn('noise:anc',fp.permitted(fp.demo(3)))
        self.assertIn('noise:adaptive',fp.permitted(fp.demo(7)))
        self.assertNotIn('onebud:on',fp.permitted(fp.demo(8)))
        self.assertEqual(fp.levels({'left':{'available':True,'level':255}})[0]['level'],-1)

    def test_discovery(self):
        mac='AA:BB:CC:00:11:22'
        renamed=dict(address=mac.lower(),name="Otto",icon="audio-headset",paired=True)
        key=dict(address="00:22:33:44:55:66",name="Keyboard",icon="input-keyboard")
        with patch.object(fp,'bt',side_effect=lambda *a:{'powered':True} if a[0]=='status' else [renamed,key]),patch.object(fp,'run',return_value=None),patch.object(fp,'load',return_value={}):
            c={}
            result=fp.operate(c,'scan')
            self.assertEqual([x['address'] for x in result['found']],[mac])
            self.assertTrue(result['found'][0]['confirm'])
            self.assertFalse(result['selected'])
            c['confirmed']=mac
            self.assertTrue(fp.operate(c,'read')['selected'])
        with patch.object(fp,'bt',return_value={}),patch.object(fp,'run',return_value=None),patch.object(fp,'load',return_value={}):
            self.assertEqual(fp.operate({},'scan')['msg'],'busFail')

    def test_find_my(self):
        data=dict(connected=True,schema_version=1,device_name="Pods A")
        chosen=dict(address="A",alias="Pods A - Find My",connected=True)
        self.assertEqual(fp.linked_status(data,chosen,[chosen]),data)
        other=dict(address="B",alias="Pods B",connected=True)
        self.assertFalse(fp.linked_status(data,other,[chosen,other]))
        other["alias"]="Pods A"
        self.assertFalse(fp.linked_status(data,chosen,[chosen,other]))

    def test_handoff(self):
        mac='00:11:22:33:44:55'
        dev=dict(address=mac,name='AirPods Pro',connected=False)
        speakers=dict(name='speakers')
        pods=dict(name='bluez_output.00_11_22_33_44_55.1',state='IDLE')
        self.default='speakers'
        self.streams='[]'
        calls=[]
        def cmd(*a,**kw):
            calls.append(a)
            if a[0]=='omarchy-bluetooth':dev['connected']=a[1]=='connect'
            if a[1]=='set-default-sink':self.default=a[2]
            if a[1]=='get-default-sink':return self.default
            if a[-1]=='sink-inputs':return self.streams
            return '[]'
        with patch.object(fp,'bt',side_effect=lambda *a:{'powered':True} if a[0]=='status' else [dev]),patch.object(fp,'run',side_effect=cmd),patch.object(fp,'audio',side_effect=lambda k:([speakers,pods] if dev['connected'] else [speakers]) if k=='sinks' else []),patch.object(fp,'load',return_value={}):
            c={}
            fp.operate(c,'read')
            fp.operate(c,'arm')
            fp.operate(c,'watch')
            self.assertFalse(dev['connected'])
            self.streams='[{"properties":{"application.name":"Music"}}]'
            fp.operate(c,'watch')
            self.assertTrue(dev['connected'])
            self.assertEqual(self.default,pods['name'])
            self.assertFalse(c['armed'])
            c['idle']=1
            fp.operate(c,'tick')
            self.assertFalse(dev['connected'])
            self.assertEqual(self.default,'speakers')
            fp.operate(c,'watch')
            self.assertEqual(calls.count(('omarchy-bluetooth','connect',mac)),1)
if __name__=='__main__':unittest.main()
