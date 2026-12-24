extends "support/screen_player.gd"
# Menu layout coverage is intentionally separate from unlocked game playthroughs.
func go():
 g=Game.instantiate();root.add_child(g);await process_frame
 g.completed=Campaign.PLAYABLE.keys();g._show_menu()
 captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty()
 for sz in [Vector2i(800,480),Vector2i(1280,720),Vector2i(1920,1080)]:
  root.size=sz; await process_frame
  var cards=0;var paged=0
  for cat in ["mission","training"]:
   g.menu._list(cat)
   for i in g.menu._rows.size():
    var b=g.menu._rows[i];b.pressed.emit();var panel=g.menu._brief.get_child(0)
    var title:Label=panel.get_child(1);var objective:Label=panel.get_child(2);var body:Label=panel.get_child(3)
    assert(title.get_visible_line_count()==title.get_line_count() and objective.get_visible_line_count()==objective.get_line_count())
    assert(title.get_rect().end.y<=objective.position.y and objective.get_rect().end.y<=body.position.y)
    assert(not body.text.is_empty());var lines=body.get_line_count();var shown=0
    var pages=g.menu._brief_pages
    for page in pages:
     assert(body.lines_skipped==shown)
     var visible=mini(lines-shown,body.get_visible_line_count())
     assert(visible>0);shown+=visible
     if pages>1:
      assert(g.menu._brief_indicator.text.ends_with("%d / %d"%[page+1,pages]))
      assert(body.get_rect().end.y<g.menu._brief_next.get_rect().position.y)
     if page<pages-1:
      var next:Button=g.menu._brief_next;assert(not next.disabled)
      input_click(next.get_global_rect().get_center());assert(g.menu._brief_page==page+1)
    assert(shown==lines and not g.world.visible)
    if pages>1:
     paged+=1;assert(g.menu._brief_next.disabled)
     key(KEY_PAGEUP);assert(g.menu._brief_page==pages-2)
     key(KEY_PAGEDOWN);assert(g.menu._brief_page==pages-1)
     if i==3 and cat=="training" and sz.x==1280:await shot("T04-last-page")
    if i==1 and cat=="mission" and sz.x==1280:
     assert(pages==1 and body.text.ends_with("рыхлую стену на востоке.") and lines==5)
     await shot("M02-entire-briefing")
    var primary:Button=b.get_node(b.focus_neighbor_right)
    assert(not primary.disabled and Rect2(Vector2.ZERO,Vector2(sz)).encloses(primary.get_global_rect()))
    cards+=1
  assert(cards==33 and paged>0)
  print("BRIEF_PAGES_OK window=",sz," complete_cards=",cards," paged=",paged," complete lines incl. final pages, no launch until chosen")
 g._show_menu();g.queue_free();await process_frame;await process_frame;quit()
