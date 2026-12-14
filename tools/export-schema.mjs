import fs from 'node:fs';
import vm from 'node:vm';
const data=vm.runInNewContext(fs.readFileSync(new URL('../qml/core/Catalog.js',import.meta.url),'utf8')+'\n({state,specs,layers,timelines,shapeNames})');
const props=Object.fromEntries(Object.entries(data.state).map(([k,v])=>[k,{type:typeof v==='number'?'number':typeof v}]));
for(const specs of Object.values(data.specs)) for(const s of specs) {
    if(!(s.key in props)) continue;
    if(s.type==='range') Object.assign(props[s.key],{minimum:s.min,maximum:s.max});
    if(s.type==='select') props[s.key].enum=s.values;
    if(s.type==='color') props[s.key].pattern='^#[0-9a-fA-F]{6}$';
}
Object.assign(props.avatarSize,{minimum:16,maximum:120});
props.icon.maxLength=8;
const layer={type:'object',required:['visible','x','y','scale','opacity','order'],additionalProperties:false,properties:{
    visible:{type:'boolean'},x:{type:'number',minimum:-100,maximum:100},y:{type:'number',minimum:-85,maximum:85},
    scale:{type:'number',minimum:45,maximum:165},opacity:{type:'number',minimum:0,maximum:100},order:{type:'number',minimum:0,maximum:12}
}};
const frame={type:'object',required:['at','shape','x','y','scale','opacity','rotate'],additionalProperties:false,properties:{
    at:{type:'number',minimum:0,maximum:100},shape:{type:'string',enum:data.shapeNames},x:{type:'number',minimum:-70,maximum:70},
    y:{type:'number',minimum:-70,maximum:70},scale:{type:'number',minimum:0,maximum:200},
    opacity:{type:'number',minimum:0,maximum:100},rotate:{type:'number',minimum:-180,maximum:180}
}};
const schema={
    $schema:'https://json-schema.org/draft/2020-12/schema',title:'Locksmith preset v1',type:'object',
    required:['version','appearance','layers','timelines'],additionalProperties:false,properties:{
        version:{const:1},appearance:{type:'object',additionalProperties:false,properties:props},
        layers:{type:'object',required:Object.keys(data.layers),additionalProperties:false,properties:Object.fromEntries(Object.keys(data.layers).map(k=>[k,layer]))},
        timelines:{type:'object',required:Object.keys(data.timelines),additionalProperties:false,properties:Object.fromEntries(Object.keys(data.timelines).map(k=>[k,{type:'array',minItems:2,maxItems:12,items:frame}]))}
    }
};
for(const name of ['schemas','presets']) fs.mkdirSync(new URL('../'+name+'/',import.meta.url),{recursive:true});
fs.writeFileSync(new URL('../schemas/preset.schema.json',import.meta.url),JSON.stringify(schema,null,2)+'\n');
fs.writeFileSync(new URL('../presets/default.json',import.meta.url),JSON.stringify({version:1,appearance:data.state,layers:data.layers,timelines:data.timelines},null,2)+'\n');
