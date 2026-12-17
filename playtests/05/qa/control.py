batch('wait 2|saves')
(slot.parent/'probe.flag').touch()
batch('continue|wait 3|saves')
snap()
batch('clock 16|wait 9|clock 1|look 78.7 1.4 -20.2|walk 77.3 -19.65')
held=answered=False
for i in range(62):
 cmd('wait 2')
 m=cmd('moment_result')
 if i%6==0:batch('read frame|read screen 25|story|notebook')
 if m.get('waiting')=='hold' and not held:
  batch('read screen 10|key E 3');held=True
 if m.get('waiting')=='answer' and not answered:
  batch('read screen 10|nod');answered=True
 if m.get('done') and answered:break
snap()
