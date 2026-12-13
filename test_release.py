import os, subprocess, tempfile, unittest, json
from pathlib import Path

ROOT=Path(__file__).resolve().parent

class ReleaseTests(unittest.TestCase):
    def test_uninstall(self):
        for failure in ('replace','invalid','ok'):
            with self.subTest(failure=failure), tempfile.TemporaryDirectory() as home:
                base=Path(home)/'.config/omarchy'
                plugin=base/'plugins/otto.funkpods'
                plugin.mkdir(parents=True)
                config=base/'shell.json'
                original={'bar':{'layout':{'right':[{'id':'otto.funkpods'},{'id':'other'}]}},'unicode':'ß'}
                config.write_text('{' if failure=='invalid' else json.dumps(original))
                config.chmod(0o640)
                before=config.read_bytes()
                launcher=Path(home)/'.local/bin/funkpods'
                launcher.parent.mkdir(parents=True)
                for f in [launcher,plugin/'funkpods']:f.write_text('test')
                mock=launcher.parent/'omarchy-shell'
                mock.write_text('#!/bin/sh\nexit 0\n')
                mock.chmod(0o700)
                if failure=='replace':
                    (Path(home)/'sitecustomize.py').write_text('import os\ndef fail(*a): raise OSError("test failure")\nos.replace=fail')
                env=dict(os.environ,HOME=home,PYTHONPATH=home,PATH=str(mock.parent)+':/usr/bin')
                result=subprocess.run([ROOT/'uninstall'],env=env,capture_output=True)
                if failure=='ok':
                    self.assertEqual(result.returncode,0,result.stderr)
                    original['bar']['layout']['right'].pop(0)
                    self.assertEqual(json.loads(config.read_text()),original)
                    self.assertEqual(config.stat().st_mode&0o777,0o640)
                    self.assertFalse(launcher.exists())
                else:
                    self.assertNotEqual(result.returncode,0)
                    self.assertTrue(launcher.exists() and plugin.exists())
                    self.assertEqual(before,config.read_bytes())
                self.assertEqual(list(base.glob('tmp*')),[])

    def test_setup_refuses_invalid_pin(self):
        script=(ROOT/'setup').read_text()
        import re
        bad=re.sub('readonly revision=.*','readonly revision=main',script)
        result=subprocess.run(['bash','-c',bad],input=b'n\n',capture_output=True)
        self.assertNotEqual(result.returncode,0)

    def test_pinned_install_and_tampering(self):
        with tempfile.TemporaryDirectory() as home:
            repo=Path(home)/'fixture'
            repo.mkdir()
            (repo/'daemon').mkdir()
            (repo/'daemon/CMakeLists.txt').write_text('# fixture')
            (repo/'setup').write_text('touch "$HOME/ran"')
            def git(*args):
                return subprocess.check_output(['git',*args],cwd=repo,text=True).strip()
            git('init','-q')
            git('add','.')
            git('-c','user.email=test@example.org','-c','user.name=Test','commit','-qm','fixture')
            script=(ROOT/'setup').read_text().replace('https://github.com/thisisgm/omarchy-pods.git',str(repo))
            import re
            script=re.sub('readonly revision=.*','readonly revision='+git('rev-parse','HEAD'),script)
            for path in ['setup','daemon/CMakeLists.txt']:
                script=re.sub(r'(no-filters '+re.escape(path)+r'\)" = )[a-f0-9]{40}',lambda m:m[1]+git('hash-object',path),script)
            for tamper in ['echo bad >> setup','touch daemon/bad','true']:
                code=script.replace('verify_source\nbash setup',tamper+'\nverify_source\nbash setup')
                result=subprocess.run(['bash','-c',code],env=dict(os.environ,HOME=home),input=b'y\ny\n\n',capture_output=True)
                self.assertEqual((Path(home)/'ran').exists(),tamper=='true',result.stderr)
