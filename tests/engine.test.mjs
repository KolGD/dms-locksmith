import fs from 'node:fs';
import vm from 'node:vm';
import assert from 'node:assert/strict';
import test from 'node:test';
const catalog=vm.runInNewContext(fs.readFileSync(new URL('../qml/core/Catalog.js',import.meta.url),'utf8')+'\n({state,styles,layers,timelines,specs,shapeNames,addMotions,deleteMotions,motions})');
const engine=vm.runInNewContext(fs.readFileSync(new URL('../qml/core/Engine.js',import.meta.url),'utf8')+'\n({fresh,applyStyle,validate,entering,leaving,timeline,contour,nextGradient,widget,ease,rest})');
test('34 source presets survive validation and JSON round trips',()=>{
    assert.equal(Object.keys(catalog.styles).length,34);
    for (const name of Object.keys(catalog.styles)) {
        const preset=engine.applyStyle(engine.fresh(catalog),name,catalog);
        const validated=engine.validate(JSON.parse(JSON.stringify(preset)),catalog);
        assert.equal(validated.appearance.style,name);
        assert.equal(validated.appearance.width,catalog.styles[name][0]);
    }
});
test('reject unsafe and malformed imported documents',()=>{
    for (const mutate of [
        d=>d.version=2,d=>d.appearance.addTime=-1,d=>d.appearance.pillStep=1e20,
        d=>d.appearance.color='url(file:///etc/passwd)',d=>d.appearance.openMotion='missing',
        d=>d.layers.Avatar.opacity=101,d=>d.timelines['Ввод'][1].at=0,
        d=>d.timelines['Ввод'][0].x='1',d=>d.appearance.useTimeline='yes'
    ]) {
        const d=engine.fresh(catalog); mutate(d);
        assert.throws(()=>engine.validate(d,catalog));
    }
});
test('all shapes morph with equal topology and finite coordinates',()=>{
    for (const a of catalog.shapeNames) for (const b of catalog.shapeNames) {
        const points=engine.contour(a,b,.42);
        assert.equal(points.length,48);
        assert.ok(points.flat().every(Number.isFinite));
    }
});
test('all entry, exit and window motions have finite endpoints',()=>{
    const s=engine.fresh(catalog).appearance;
    for (const name of Object.keys(catalog.addMotions)) {
        s.addMotion=name;
        for (const t of [0,.1,.42,.8,1]) assert.ok(Object.values(engine.entering(t,s,catalog.addMotions,0)).filter(v=>typeof v==='number').every(Number.isFinite));
        assert.equal(engine.entering(1,s,catalog.addMotions,0).opacity,100);
    }
    for (const name of Object.keys(catalog.deleteMotions)) {
        s.deleteMotion=name;
        assert.equal(engine.leaving(1,s,catalog.deleteMotions,engine.rest(s),0,6,true,catalog.addMotions).opacity,0);
    }
    for (const name of Object.keys(catalog.motions)) {
        assert.ok(engine.widget(.5,name,catalog.motions,s,false).every(Number.isFinite));
        assert.equal(engine.widget(1,name,catalog.motions,s,true)[5],catalog.motions[name][0][5]);
    }
});
test('gradient moves once, reflects at the boundaries and never rotates',()=>{
    let p={position:50,direction:1};
    for (let i=0;i<100;i++) {
        p=engine.nextGradient(p.position,p.direction,22);
        assert.ok(p.position>=0 && p.position<=100);
    }
    assert.equal(engine.nextGradient(50,1,22).position,72);
    assert.equal(engine.nextGradient(94,1,22).direction,-1);
});
test('timeline clamps outside endpoints, sorts frames, and handles exact keyframes',()=>{
    const s=engine.fresh(catalog).appearance;
    const frames=[{at:80,shape:'Точка',x:30,y:0,scale:100,opacity:100,rotate:0},{at:20,shape:'Тире',x:0,y:25,scale:50,opacity:0,rotate:-10}];
    assert.equal(engine.timeline(0,frames,s).x,0);
    assert.equal(engine.timeline(1,frames,s).x,30);
    assert.equal(engine.timeline(.2,frames,s).opacity,0);
});
