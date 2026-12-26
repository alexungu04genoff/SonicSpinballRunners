import {writeFileSync} from 'node:fs'
export default async function({run}){
 for(const [name,data] of await run('Array.from(document.querySelectorAll("canvas"),c=>[c.id,c.toDataURL("image/png").split(",")[1]])')){
  writeFileSync(new URL('./assets/'+name+'.png',import.meta.url),Buffer.from(data,'base64'))
 }
}
