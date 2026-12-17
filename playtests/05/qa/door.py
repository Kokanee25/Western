batch('read folk|look 75.28 1.75 -19.56|read look|read screen 10|key E|wait 1.5|read player|read look|read screen 10')
batch('look 74.62 1.6 -19.56|key W 1.35|read player|read look|read screen 10|walk 74.62 -19.56|read player|walk 74.62 -14|read player|walk doctor_steps|read player')
snap()
exec((base/'qa/service.py').read_text().split("batch('look")[0])
batch('goto doctor_steps')
to(10.4,32)
batch('walk doctor|walk 74.62 -12.9|look joe')
for _ in range(38):
 cmd('wait 1.6')
 if cmd('moment_result').get('waiting'):
  snap()
  batch('nod|wait 5|walk doctor_steps')
  break
snap()
for _ in range(14):
 cmd('wait 9');snap()
 facts=cmd('story')['facts']
 if facts.get('nojustice.trail') or facts.get('nojustice.met')=='declined':break
