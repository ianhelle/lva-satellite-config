#!/usr/bin/env python3
import argparse, asyncio, json, logging
from math import ceil
import gpiozero, spidev, websockets

NUM_LEDS=3
LEDS_GPIO=12
RGB_MAP={"rgb":[3,2,1]}
BLACK=(0,0,0); RED=(255,0,0); AMBER=(255,120,0); BLUE=(0,0,255); DIM_BLUE=(0,0,35); DIM_AMBER=(35,12,0); GREEN=(0,255,0)
LOG=logging.getLogger(__name__)

class APA102:
    MAX_BRIGHTNESS=31; LED_START=0b11100000
    def __init__(self,num_led,global_brightness,bus=0,device=1):
        self.num_led=num_led; self.rgb=RGB_MAP["rgb"]; self.global_brightness=min(global_brightness,31)
        self.leds=[self.LED_START,0,0,0]*num_led
        self.spi=spidev.SpiDev(); self.spi.open(bus,device); self.spi.max_speed_hz=8000000
    def set_pixel(self,n,r,g,b):
        if not 0 <= n < self.num_led: return
        idx=4*n; self.leds[idx]=self.LED_START|self.global_brightness
        self.leds[idx+self.rgb[0]]=r; self.leds[idx+self.rgb[1]]=g; self.leds[idx+self.rgb[2]]=b
    def show(self):
        self.spi.xfer2([0]*4); data=list(self.leds)
        while data: self.spi.xfer2(data[:32]); data=data[32:]
        self.spi.xfer2([0xFF]*4)
    def cleanup(self): self.spi.close()

class Controller:
    def __init__(self,leds): self.leds=leds; self.task=None; self.muted=False
    def fill(self,c):
        for i in range(NUM_LEDS): self.leds.set_pixel(i,*c)
        self.leds.show()
    async def stop(self):
        if self.task:
            self.task.cancel()
            try: await self.task
            except asyncio.CancelledError: pass
            self.task=None
    async def state(self,s):
        await self.stop()
        if self.muted: self.fill(RED); return
        if s=="idle": self.fill(BLACK)
        elif s=="wake": self.fill(BLUE)
        elif s=="listening": self.task=asyncio.create_task(self.rotate(BLUE,DIM_BLUE,0.22))
        elif s=="thinking": self.task=asyncio.create_task(self.rotate(AMBER,DIM_AMBER,0.12))
        elif s=="speaking": self.fill(GREEN)
        elif s=="error": self.fill(RED)
    async def rotate(self,fg,bg,delay):
        p=0
        while True:
            for i in range(NUM_LEDS): self.leds.set_pixel(i,*(fg if i==p else bg))
            self.leds.show(); p=(p+1)%NUM_LEDS; await asyncio.sleep(delay)

async def handle(c,e):
    t=e.get("event"); d=e.get("data",{})
    if t=="snapshot":
        c.muted=d.get("muted",False)
        if c.muted: await c.state("idle")
    elif t=="idle": await c.state("idle")
    elif t=="wake_word_detected": await c.state("wake")
    elif t=="listening": await c.state("listening")
    elif t=="thinking": await c.state("thinking")
    elif t=="tts_speaking": await c.state("speaking")

async def run(uri,c):
    while True:
        try:
            async with websockets.connect(uri) as ws:
                LOG.info("Connected to %s",uri)
                async for msg in ws:
                    try: e=json.loads(msg)
                    except json.JSONDecodeError: continue
                    await handle(c,e)
        except asyncio.CancelledError: raise
        except Exception as ex:
            LOG.warning("LVA connection lost: %s",ex); await c.state("error"); await asyncio.sleep(2)

async def main():
    p=argparse.ArgumentParser(); p.add_argument("--uri",default="ws://127.0.0.1:6055"); p.add_argument("--led-brightness",type=int,default=10); p.add_argument("--debug",action="store_true"); a=p.parse_args()
    logging.basicConfig(level=logging.DEBUG if a.debug else logging.INFO)
    power=gpiozero.LED(LEDS_GPIO,active_high=False); power.on(); leds=APA102(NUM_LEDS,a.led_brightness); c=Controller(leds)
    try: c.fill(BLACK); await run(a.uri,c)
    finally: await c.stop(); c.fill(BLACK); leds.cleanup(); power.off()

if __name__=="__main__":
    try: asyncio.run(main())
    except KeyboardInterrupt: pass
