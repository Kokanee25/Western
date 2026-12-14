"""A/B driver for a complete Western checkout. Never launch concurrent valley runs."""
import shutil,subprocess,tempfile
from pathlib import Path
here=Path(__file__).resolve().parent
root=here.parents[1]
def run():
    if not (root/'tools/perf_bench.gd').is_file() or not (root/'addons/saltcreek_native/bin').is_dir():
        raise SystemExit('Requires full Western checkout with the native plugin built via tools/setup.sh.')
    if not (here/'private/wool_test.grip.json').is_file():
        raise SystemExit('Run make_fixture.py in the lab first.')
    out=here/'out'
    out.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=root,prefix='grip_bench_') as tmp:
        work=Path(tmp)
        for name in ('grip.gd','panel.gd','study_hand.gd'):
            shutil.copyfile(here/name,work/name)
        shutil.copyfile(here/'rr_crowd.gd.in',work/'run.gd')
        for i,active in enumerate((False,True,True,False)):
            prefix=out/f"room_{i}_{'active' if active else 'base'}"
            report=prefix.with_suffix('.json')
            args=['godot','--headless','--fixed-fps','60','-s','res://'+work.name+'/run.gd','--','--world=valley','--scene=rr_crowd','--no-ablate','--seconds=30','--out='+str(report)]
            if active:args.append('--grip-on')
            print(' '.join(args),flush=True)
            with prefix.with_suffix('.log').open('w') as log:
                subprocess.run(args,cwd=root,stdout=log,stderr=subprocess.STDOUT,check=True)
            text=prefix.with_suffix('.log').read_text()
            if 'rr_crowd:' not in text or ('GRIP_WORKLOAD_ACTIVE' in text)!=active or 'SCRIPT ERROR:' in text or not report.exists():
                raise RuntimeError('Invalid sample. Inspect '+str(prefix))
if __name__=='__main__':run()
