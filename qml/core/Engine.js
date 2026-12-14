// Pure rendering math. This module never receives password text or key events.
function clamp(v, lo, hi) { return Math.max(lo, Math.min(hi, v)); }
function mix(a, b, t) { return a + (b - a) * t; }
function clone(v) { return JSON.parse(JSON.stringify(v)); }
function bezier(t, x1, y1, x2, y2) {
    if (t <= 0 || t >= 1) return clamp(t, 0, 1);
    function value(u, a, b) { return 3*(1-u)*(1-u)*u*a + 3*(1-u)*u*u*b + u*u*u; }
    var lo = 0, hi = 1;
    for (var i = 0; i < 20; i++) {
        var mid = (lo + hi) / 2;
        if (value(mid, x1, x2) < t) lo = mid; else hi = mid;
    }
    return value((lo+hi)/2, y1, y2);
}
function ease(t, s) {
    if (s.easing === "Linear") return t;
    if (s.easing === "Ease In Out") return t < .5 ? 2*t*t : 1-Math.pow(-2*t+2, 2)/2;
    if (s.easing === "Overshoot") return 1+2.7*Math.pow(t-1,3)+1.7*Math.pow(t-1,2);
    if (s.easing === "Custom Bézier") return bezier(t, s.x1, s.y1, s.x2, s.y2);
    return 1-(1-t)*(1-t);
}
function rest(s) {
    return {from:s.end,to:s.end,morph:1,x:0,y:0,scale:100,opacity:100,rotate:0,bg:1,blur:0};
}
function morph(t, s) {
    if (s.morph === "Прямой") return [s.start,s.end,t];
    var middle = {"Soft Morph":"Кольцо",Crystal:"Ромб",Liquid:"Точка",
        "Material Morph":"Ромб",Pulse:"Кольцо",Origami:"Квадрат",Digital:"Полоса"}[s.morph] || "Ромб";
    var split = clamp(s.morphAt/100,.01,.99);
    var p = t < split ? t/split : (t-split)/(1-split);
    if (s.morph === "Digital") p = Math.round(p*5)/5;
    else if (s.morph === "Origami") p = Math.pow(p,.55);
    else if (s.morph === "Crystal") p *= p;
    else p = p*p*(3-2*p);
    return t < split ? [s.start,middle,p] : [middle,s.end,p];
}
function entering(t, s, motions, drift) {
    var m = motions[s.addMotion], e = ease(t,s), r = 1-e;
    var wave = Math.sin(t*Math.PI*2)*(1-t), shapes = morph(t,s);
    var pulse = s.addMotion === "Ripple" ? Math.sin(t*Math.PI)*.65 : 0;
    var spring = s.addMotion === "Spring" ? wave*.35 : 0;
    var distortion = s.addMotion === "Glitch" ? Math.sin(t*48)*(1-t)*9 : 0;
    var bg = {Static:1,Pulse:1+Math.sin(t*Math.PI)*.62,Ripple:.35+e*.65,
        Fade:.8+e*.2,Counter:1+wave*.39}[s.bgMotion];
    return {from:shapes[0],to:shapes[1],morph:shapes[2],
        x:(m[0]*s.distance+drift)*r+distortion,y:m[1]*s.distance*r,
        scale:mix(m[2],1,e)*100+(pulse+spring)*100,
        opacity:mix(m[4],100,clamp(e,0,1)),rotate:m[3]*r,bg:bg,blur:0};
}
function leaving(t, s, motions, start, index, count, bulk, addMotions) {
    if (!bulk && s.deleteMotion === "Обратный ввод") {
        var reverse = entering(1-t,s,addMotions,0);
        reverse.opacity = start.opacity*(1-t);
        return reverse;
    }
    var m = motions[s.deleteMotion].slice(), d = index-(count-1)/2;
    if (bulk) {
        if (s.bulk === "Implosion" || s.bulk === "Black Hole") m = [-d*.75,0,0,s.bulk === "Black Hole" ? 220 : 0];
        if (s.bulk === "Explosion") m = [d*.85,-.8,.32,d*20];
        if (s.bulk === "Domino") m = [.6,.85,.5,85];
        if (s.bulk === "Wave") m = [.2,-1.25,.5,12];
    }
    var e = 1-(1-t)*(1-t);
    return {from:start.morph < .5 ? start.from : start.to,to:s.exit,morph:clamp((t-.1)/.64,0,1),
        x:mix(start.x,m[0]*s.distance,e)+(bulk && s.bulk === "Black Hole" ? Math.sin(t*6)*20*(1-t) : 0),
        y:mix(start.y,m[1]*s.distance,e),
        scale:mix(start.scale,m[2]*100,e)+(s.deleteMotion === "Elastic" ? Math.sin(t*14)*24*(1-t) : 0),
        opacity:mix(start.opacity,0,Math.max(0,(t-.1)/.9)),rotate:start.rotate+m[3]*e,
        bg:mix(start.bg,.75,clamp(t/.15,0,1)),
        blur:s.deleteMotion === "Мягкое размытие" || s.deleteMotion === "Dissolve" ? e*5 : 0};
}
function delay(s, index, count, bulk) {
    if (!bulk) return 0;
    if (s.bulk === "Cascade") return (count-1-index)*s.stagger;
    return ["Reverse Cascade","Domino","Wave"].indexOf(s.bulk) >= 0 ? index*s.stagger : 0;
}
function timeline(t, frames, s) {
    var f = frames.slice().sort(function(a,b) { return a.at-b.at; });
    var percent = clamp(t,0,1)*100, a = f[0], b = f[f.length-1];
    if (percent <= a.at) b = a;
    else if (percent >= b.at) a = b;
    else for (var i=1;i<f.length;i++) {
        if (f[i].at >= percent) { a=f[i-1]; b=f[i]; break; }
    }
    var u = a.at === b.at ? 0 : ease((percent-a.at)/(b.at-a.at),s);
    var p = {from:a.shape,to:b.shape,morph:clamp(u,0,1),bg:1,blur:0};
    ["x","y","scale","opacity","rotate"].forEach(function(k) { p[k]=mix(a[k],b[k],u); });
    return p;
}
function widget(t, name, motions, s, closing) {
    var frames = motions[name], time = clamp(ease(t,s),0,1);
    if (closing) time = 1-time;
    var pos = time*(frames.length-1), i = Math.min(frames.length-2,Math.floor(pos));
    var a = frames[i], b = frames[i+1], u = pos-i;
    return [0,1,2,3,4,5,6,7].map(function(k) {
        return mix(a[k] || 0,b[k] || 0,u);
    });
}
function nextGradient(position, direction, step) {
    var p = clamp(position + direction*step,0,100);
    return {position:p,direction:p === 0 || p === 100 ? -direction : direction};
}
function shapePoints(shape) {
    var points = [];
    for (var i=0;i<48;i++) {
        var a=i*Math.PI/24-Math.PI/2, x=Math.cos(a), y=Math.sin(a), r=9;
        function box(w,h,p) { return 1/Math.pow(Math.pow(Math.abs(x/w),p)+Math.pow(Math.abs(y/h),p),1/p); }
        if (shape === "Тире") r=box(14,3.2,5);
        if (shape === "Ромб") r=12/(Math.abs(x)+Math.abs(y));
        if (shape === "Квадрат") r=box(8.5,8.5,8);
        if (shape === "Полоса") r=box(3.4,13,5);
        if (shape === "Звезда") r=5+7*Math.pow(Math.abs(Math.cos(2*a)),5);
        if (shape === "Астериск") r=4+8*Math.pow(Math.abs(Math.cos(3*a)),5);
        if (shape === "Крест") r=4+7.5*Math.pow(Math.abs(Math.sin(2*a)),5);
        if (shape === "Шестиугольник") {
            var sector=((a+Math.PI/2+Math.PI/6+Math.PI*2)%(Math.PI/3))-Math.PI/6;
            r=9/Math.cos(sector);
        }
        points.push([x*r,y*r]);
    }
    return points;
}
function contour(from, to, progress) {
    var a=shapePoints(from), b=shapePoints(to), t=clamp(progress,0,1);
    return a.map(function(p,i) { return [mix(p[0],b[i][0],t),mix(p[1],b[i][1],t)]; });
}
function applyStyle(doc, name, catalog) {
    var d=clone(doc), v=catalog.styles[name];
    if (!v) throw new Error("Неизвестный пресет");
    var s=d.appearance;
    Object.assign(s,{style:name,width:v[0],height:v[1],radius:v[2],color:v[3],line:v[4],
        end:v[8],background:v[9],alpha:name === "Ultra Minimal" ? 0 : name === "Floating Glass" ? 55 : name === "Outline" ? 42 : 94,
        stroke:name === "Brutalist" ? 3 : name === "Fragments" || name === "Ultra Minimal" ? 0 : 1,
        ink:name === "Terminal" ? "#8ef9b6" : name === "Obsidian" ? "#f2cd93" : "#eee2ff",
        size:name === "Waveform" ? 18 : 14,gap:name === "Floating Orbs" ? 9 : 6,
        avatarSize:name === "Portrait" ? 68 : name === "Circular" ? 50 : name === "Solar Dial" ? 60 : name === "Keyhole" ? 42 : 45,
        icon:name === "Terminal" ? ">_" : name === "Sci-Fi HUD" ? "⊞" : "◇"},v[10] || {});
    d.layers.Avatar.visible=v[5];
    d.layers["Lock Icon"].visible=v[6];
    d.layers["Submit Button"].visible=v[7];
    d.layers["Hint Text"].visible=(v[10] || {}).showHint !== false && name !== "Ultra Minimal";
    delete s.showHint;
    return d;
}
function fresh(catalog) {
    return {version:1,appearance:clone(catalog.state),layers:clone(catalog.layers),timelines:clone(catalog.timelines)};
}
function validate(doc, catalog) {
    if (!doc || doc.version !== 1 || !doc.appearance || !doc.layers || !doc.timelines)
        throw new Error("Нужен документ Locksmith версии 1");
    var out=fresh(catalog), s=doc.appearance;
    function keys(value, allowed) {
        if (typeof value !== "object" || Array.isArray(value)) throw new Error("Нужен объект JSON");
        Object.keys(value).forEach(function(key) {
            if (allowed.indexOf(key)<0) throw new Error("Неизвестное свойство: "+key);
        });
    }
    keys(doc,["version","appearance","layers","timelines"]);
    keys(s,Object.keys(out.appearance));
    keys(doc.layers,Object.keys(out.layers));
    keys(doc.timelines,Object.keys(out.timelines));
    var specs=[];
    Object.keys(catalog.specs).forEach(function(tab) { specs=specs.concat(catalog.specs[tab]); });
    Object.keys(out.appearance).forEach(function(key) {
        var value=s[key], def=out.appearance[key];
        if (value === undefined) return;
        if (typeof value !== typeof def || typeof value === "number" && !isFinite(value))
            throw new Error("Неверное значение: "+key);
        var rules=specs.filter(function(r) { return r.key === key; });
        rules.forEach(function(r) {
            if (r.type === "range" && (value < r.min || value > r.max)) throw new Error("Вне диапазона: "+key);
            if (r.type === "select" && r.values.indexOf(value) < 0) throw new Error("Неизвестное значение: "+key);
            if (r.type === "color" && !/^#[0-9a-fA-F]{6}$/.test(value)) throw new Error("Неверный цвет: "+key);
        });
        if (key === "avatarSize" && (value < 16 || value > 120)) throw new Error("Неверный размер аватара");
        if (key === "icon" && value.length > 8) throw new Error("Слишком длинная иконка");
        out.appearance[key]=value;
    });
    Object.keys(out.layers).forEach(function(key) {
        var v=doc.layers[key];
        if (!v || typeof v.visible !== "boolean") throw new Error("Неверный слой: "+key);
        keys(v,["visible","x","y","scale","opacity","order"]);
        out.layers[key].visible=v.visible;
        ["x","y","scale","opacity","order"].forEach(function(k) {
            var bounds={x:[-100,100],y:[-85,85],scale:[45,165],opacity:[0,100],order:[0,12]}[k];
            if (typeof v[k] !== "number" || !isFinite(v[k]) || v[k]<bounds[0] || v[k]>bounds[1])
                throw new Error("Неверное свойство слоя: "+k);
            out.layers[key][k]=v[k];
        });
    });
    Object.keys(out.timelines).forEach(function(key) {
        var frames=doc.timelines[key];
        if (!Array.isArray(frames) || frames.length<2 || frames.length>12) throw new Error("Нужно от 2 до 12 кадров");
        var seen={};
        out.timelines[key]=frames.map(function(f) {
            if (!f || typeof f !== "object") throw new Error("Неверный кадр");
            keys(f,["at","shape","x","y","scale","opacity","rotate"]);
            if (catalog.shapeNames.indexOf(f.shape)<0) throw new Error("Неизвестная форма кадра");
            var copy={shape:f.shape};
            Object.keys({at:0,x:0,y:0,scale:0,opacity:0,rotate:0}).forEach(function(k) {
                var bounds={at:[0,100],x:[-70,70],y:[-70,70],scale:[0,200],opacity:[0,100],rotate:[-180,180]}[k];
                if (typeof f[k] !== "number" || !isFinite(f[k]) || f[k]<bounds[0] || f[k]>bounds[1])
                    throw new Error("Неверный кадр: "+k);
                copy[k]=f[k];
            });
            if (seen[f.at]) throw new Error("Кадры должны иметь разное время");
            seen[f.at]=true;
            return copy;
        }).sort(function(a,b) { return a.at-b.at; });
    });
    return out;
}
