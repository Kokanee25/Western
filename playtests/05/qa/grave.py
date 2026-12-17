exec((base/'qa/service.py').read_text().split("batch('look")[0])
batch('read folk|goto undertaker_steps|look undertaker')
to(7.92,14)
batch('wait 15|read folk|moment_result|wait 15|read folk|moment_result|goto church|look -95 12 -190')
to(9.87,12)
batch('goto cemetery|walk -102 -193.6|look -104 11 -197|read folk')
snap()
for i in range(32):
 cmd('wait 10')
 m=cmd('moment_result')
 batch('read frame|read screen 30|story|notebook')
 if i%5==0:cmd('read folk')
 if m.get('done') or m.get('state')=='leave':break
batch('read folk|read screen 75')
