const test=require("node:test"), assert=require("node:assert/strict"), A=require("./model");
const end=s=>{for(const id of A.goal(s).slice(s.step)){ s=A.advance(s,{type:"tool",id}); s=A.advance(s,{type:"apply",id:A.destination(s)}); } return s; };
for(const chapter of ["fair","salon","spa"])test(chapter+" visitor deck rotates only after completed goal",()=>{
  let s=A.begin(chapter);
  for(let i=0;i<A.rooms[chapter].visitors.length;i++){
    assert.equal(s.index,i);
    assert.equal(A.advance(s,{type:"next"}),s);
    const wanted=A.goal(s)[0], wrong=A.tools(s).find(id=>id!==wanted);
    assert.equal(A.advance(s,{type:"tool",id:wrong}).step,0);
    assert.equal(A.advance(s,{type:"apply",id:A.destination(s)}).step,0);
    let selected=A.advance(s,{type:"tool",id:wanted});
    assert.equal(A.advance(selected,{type:"apply",id:"wrong-place"}).step,0);
    s=end(s); assert.equal(s.phase,"delight");
    assert.equal(A.advance(s,{type:"tool",id:wanted}),s);
    s=A.advance(s,{type:"next"});
  }
  assert.deepEqual(s,A.begin(chapter));
});
for(const door of A.doors)test(door.label+" opens directly and returns without state bleed",()=>{
  const hall=A.begin("dress");
  const opened=A.advance(hall,{type:"open",id:door.id});
  assert.equal(opened.door,door.id); assert.ok(A.scenes[door.id]);
  assert.equal(A.advance(opened,{type:"back"}).door,null);
  const delighted=end(opened); assert.equal(delighted.phase,"delight");
  assert.equal(A.advance(delighted,{type:"next"}).door,null);
});
test("runway needs outfit then walk; no vote, score, or retry penalty",()=>{
  const opened=A.advance(A.begin(),{type:"open",id:"runway"});
  const wrong=A.advance(opened,{type:"tool",id:"walk"});
  assert.equal(wrong.armed,null);
  const first=A.advance(A.advance(opened,{type:"tool",id:"outfit"}),{type:"apply",id:"stage"});
  assert.deepEqual([first.step,first.phase,A.goal(first)[first.step]],[1,"need","walk"]);
  const final=end(first);
  assert.equal(final.phase,"delight");
  assert.equal(A.advance(final,{type:"retry"}).step,0);
  assert.equal(A.advance(final,{type:"retry"}).look,final.look);
  for(const k of ["vote","score","rank","currency"])assert.equal(final[k],undefined);
});

test("wardrobe preview works without leaving the room and stays on when returning",()=>{
  let s=A.advance(A.begin(),{type:"wardrobe"});
  assert.equal(s.look,1);
  s=A.advance(s,{type:"open",id:"nails"}); assert.equal(s.look,1);
  s=A.advance(s,{type:"back"}); assert.equal(s.look,1);
});
