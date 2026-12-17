def to(hour,scale):
 t=cmd('clock '+str(scale))['clock']
 h,m=map(int,t.split(':'))
 dt=(hour-h-m/60)*112.5/scale
 if dt>0:cmd(f'wait {dt:.2f}')
 cmd('clock 1')
batch('look 74.62 1.45 -19.1|key W 1.2|read player|walk 74.62 -14|read player|walk doctor_steps|read player|walk undertaker_steps run|read player')
cmd('goto undertaker_steps')
cmd('look undertaker')
to(7.93,14)
batch('read folk|wait 10|read frame|read folk|moment_result|read screen 20|wait 12|read folk|moment_result|wait 10|moment_result')
batch('goto church|look -95 12 -190')
to(9.86,12)
batch('goto cemetery|walk -102 -193.6|look -104 11 -197|read folk')
snap()
for _ in range(13):
 cmd('wait 10');snap()
batch('read folk|read screen 75')
