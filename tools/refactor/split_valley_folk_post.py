p='src/people/valley_folk.gd'
s=open(p).read()
s=s.replace('func _init() -> void:\n\tname = "Folk"\n','func _init() -> void:\n\tname = "Folk"\n\troster = FolkRoster.new(self)\n\tdaybook = FolkDayBook.new(self)\n\tindoors = FolkIndoors.new(self)\n\tsaver = FolkSave.new(self)\n',1)
L=s.split('\n')
k=next(i for i,l in enumerate(L) if l.startswith('var layout'))
L[k:k]=['## Its helpers (#1365): the code, by what it works on; the state stays here, where the town calls.',
'var roster: FolkRoster','var daybook: FolkDayBook','var indoors: FolkIndoors','var saver: FolkSave']
open(p,'w').write('\n'.join(L))
docs={
'folk_roster.gd':"""## ValleyFolk's roster (#1365, split from valley_folk.gd, moves only): who the town's people are and
## where they stand. The set and its points (lots, halls, the bar and table, the piano and band, the
## seats), each man's spot, door, home and dials, building men and bringing them into the world or
## out of it (`_bring`, `_send_off`, `_gone`), the acts' men (take, seize, borrow, lend, call out) and
## the report.""",
'folk_day_book.gd':"""## ValleyFolk's day book (#1365, split from valley_folk.gd, moves only): the town's day by the clock.
## Seeing (nobody comes or goes where you can see it), the clock and the calendar, each man's blocks,
## legs and rounds, the step that walks or places everyone (`_step`), the buildings on the book. The
## murder's check and the story's beats (No Law's murder, the morning, the carry, the sheriff's
## scene, the funeral, the dead in the street) and the lines (talk, chat, barks, the room's lines,
## the news) are here too: both run off the clock.""",
'folk_indoors.gd':"""## ValleyFolk's indoors (#1365, split from valley_folk.gd, moves only): doors and who's behind them.
## Door points and leaves, knocks and the shops that answer them, damage heard indoors, the hurt
## man by a door, taken in at the doctor's, the dead laid out, and the kept (`kept`: men hurt
## indoors, their wounds run on to the clock, died indoors).""",
'folk_save.gd':"""## ValleyFolk's save (#1365, split from valley_folk.gd, moves only): what a save keeps of the town's
## day (`save_dict`) and putting it back (`load_dict`, `load_laid`); the shape unchanged.""",
}
for f,d in docs.items():
    q='src/people/'+f
    s=open(q).read().replace('@@DOC@@',d)
    open(q,'w').write(s)
