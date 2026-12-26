'use client';
import { useEffect, useRef } from 'react';

export default function FeedPlayback() {
  const marker = useRef<HTMLSpanElement>(null);
  const soundOn = useRef(false);
  useEffect(() => {
    const feed = marker.current?.parentElement;
    if (!feed || typeof IntersectionObserver === 'undefined') return;
    const play = (v: HTMLVideoElement) => {
      v.muted = !soundOn.current;
      v.play().catch(() => { v.muted = true; v.play().catch(() => {}); });
    };
    const observer = new IntersectionObserver(entries => {
      entries.forEach(e => {
        const v = e.target as HTMLVideoElement;
        if (e.intersectionRatio >= 0.6) play(v); else v.pause();
      });
    }, { threshold: [0, 0.6] });
    const observe = () => feed.querySelectorAll('video').forEach(v => observer.observe(v));
    observe();
    const changes = new MutationObserver(observe);
    changes.observe(feed, { childList: true, subtree: true });
    const click = (e: Event) => {
      const target = e.target;
      if (!(target instanceof Element) || target.closest('button,a,input,textarea,select,label')) return;
      const video = target.closest('article')?.querySelector('video');
      if (!video) return;
      soundOn.current = video.muted;
      play(video);
    };
    feed.addEventListener('click', click);
    return () => { changes.disconnect(); observer.disconnect(); feed.removeEventListener('click', click); };
  }, []);
  return <span hidden ref={marker}/>;
}
