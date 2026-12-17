exec((base/'qa/service.py').read_text().split("batch('look")[0])
batch('read folk|look 74.62 1.45 -19.55|key A 0.45|read player|key W 1.1|read player|key D 0.8|read player|key W 1|read player|read folk|walk 74.62 -19.51|read player|walk 74.62 -14|read player|walk doctor_steps|read player|goto doctor_steps')
to(10.4,32)
batch('walk doctor|walk 74.62 -12.9|look joe')
for _ in range(32):
 cmd('wait 2')
 a=cmd('read screen 10')['screen']
 if any('You coming?' in l['text'] or 'Nod or shake' in l['text'] for l in a['text']):break
snap()
batch('nod|wait 5|walk doctor_steps')
snap()
for _ in range(10):
 cmd('wait 10');snap()
batch('walk -1290 1222|wait 23');snap()
