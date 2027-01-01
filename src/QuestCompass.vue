<script setup>
import {computed,ref,watch} from 'vue'
import {landmarks,academyBearing} from './navigation.js'
const props=defineProps({goal:String,godot:Boolean,pose:Object,yaw:Number,classic:Object})
const reading=computed(()=>props.godot?academyBearing(props.goal,props.pose,props.yaw):
 props.classic?.id===props.goal?props.classic:null)
const spin=ref(0)
watch(reading,r=>{
 if(!r||r.arrived)return
 const delta=r.angle-spin.value
 spin.value+=Math.atan2(Math.sin(delta),Math.cos(delta))
},{immediate:true})
</script>
<template>
 <div v-if="reading" class="compass" :class="{arrived:reading.arrived}" aria-label="Путь к заданию">
  <div class="dial">
   <strong v-if="reading.arrived">E</strong>
   <svg v-else viewBox="0 0 48 48" width="46" height="46" aria-hidden="true" :style="{transform:'rotate('+spin+'rad)'}">
    <path d="M24 4 41 41 24 33 7 41Z" fill="#ffdb83" stroke="#fff5c9" stroke-width="2" stroke-linejoin="round"/>
    <path d="M24 7 38 38 24 31Z" fill="#e7923b"/>
   </svg>
  </div>
  <div><b>{{landmarks[goal]}}</b><span v-if="!reading.arrived"> · {{reading.distance}} м</span>
   <div class="action" v-if="reading.arrived">Нажми E для задания</div>
   <div class="action" v-else>{{reading.direction}} · {{reading.keys}}</div>
  </div>
 </div>
</template>
<style scoped>
.compass{pointer-events:none;user-select:none;position:absolute;left:50%;transform:translateX(-50%);top:12px;display:flex;align-items:center;gap:12px;padding:8px 20px 8px 9px;width:max-content;max-width:96%;border:1px solid #e8c788ab;border-radius:38px;background:#17142cec;color:#fff4d7;box-shadow:0 4px 15px #100a2055;font:16px/1.35 system-ui,sans-serif}
.godot-fullscreen .compass{top:calc(env(safe-area-inset-top) + 14px)}
.dial{width:50px;height:50px;flex:none;border-radius:50%;display:grid;place-items:center;background:#332849;border:1px solid #f6d9a577;color:#83ffda;font-size:26px}
.arrived,.arrived .dial{border-color:#82ebce}
.compass span{color:#ffdc92}.action{color:#96f4de;font-weight:600;font-size:.94em}
svg{transition:transform .14s linear}
@media(max-width:600px){.compass{top:8px;font-size:14px;gap:8px;padding:6px 12px 6px 6px;max-width:calc(100% - 20px)}.godot-fullscreen .compass{top:max(8px,env(safe-area-inset-top))}}
@media(prefers-reduced-motion:reduce){svg{transition:none}}
</style>
