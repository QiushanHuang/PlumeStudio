"""Alternate standalone, isolated benchmark builds and report per-operation medians."""
import json
import re
import statistics
import subprocess
import sys
from pathlib import Path

def measure(executable, *args):
    run = subprocess.run(['/usr/bin/time', '-l', executable, *args], text=True,
                         capture_output=True, check=True)
    result = {}
    for line in run.stdout.splitlines():
        if line.startswith('case '):
            continue
        name, *values = line.split()
        result[name] = dict(zip(('cpu_ms','renders','cursors','decodes'),map(float,values)))
    for field, label in [('rss','maximum resident set size'),('footprint','peak memory footprint')]:
        peak = re.search(r'(\d+)\s+'+label, run.stderr)
        if peak:
            result.setdefault('memory',{})[field+'_MiB'] = round(int(peak[1])/(2**20),2)
    return result

def medians(samples):
    return {case:{field:statistics.median(sample[case][field] for sample in samples)
                  for field in values} for case,values in samples[0].items()}

if __name__ == '__main__':
    old,new,output = sys.argv[1:4]
    variants = {'v1.1':[old], 'v1.2':[new], 'v1.2-drag':[new,'--gesture']}
    series = {name:[] for name in variants}
    for index in range(3):
        order = list(variants)
        for name in order[index:]+order[:index]:
            trial = measure(*variants[name])
            series[name].append(trial)
            print(index+1, name, {k:v.get('cpu_ms',v) for k,v in trial.items()},flush=True)
            Path(output).write_text(json.dumps({'runs':series},indent=2))
    median={key:medians(trials) for key,trials in series.items()}
    Path(output).write_text(json.dumps({'median':median,'runs':series},indent=2)+'\n')
