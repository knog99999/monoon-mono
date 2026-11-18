#!/usr/bin/env python3
"""무료 스톡 영상 API에서 세로 영상을 모아 PoC용 5초 쇼츠 샘플로 만든다.

흐름: 키워드 검색 → 세로 비율만 남김 → mp4 받기
     → ffmpeg로 앞 N초, 720x1280으로 다시 인코딩(소리는 있으면 유지) → 첫 프레임 썸네일
     → manifest.json에 출처와 촬영자 정보를 함께 기록.

제공처
  pixabay (기본): 환경변수 PIXABAY_API_KEY. 로그인하면 API 문서 페이지에서 키를 볼 수 있다.
  pexels         : 환경변수 PEXELS_API_KEY. (2026-11 현재 새 키 발급 일시 중단)

필요: ffmpeg/ffprobe. 표준 라이브러리만 쓴다.
같은 출력 폴더로 다시 돌리면 이미 만든 영상은 건너뛰고 이어서 받는다.
검색 응답은 24시간 동안 출력 폴더의 .cache에 저장해 다시 쓴다 (Pixabay 요구사항).
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
from dataclasses import dataclass
from pathlib import Path
from typing import Callable, Iterator

USER_AGENT = "sample-shorts-collector/1.0"
CACHE_TTL = 24 * 60 * 60

DEFAULT_QUERIES = [
    "street", "alley", "cafe", "coffee", "bakery", "food", "market",
    "park", "playground", "dog", "cat", "flowers", "rain", "sunset",
    "night city", "subway", "bicycle", "river", "autumn leaves", "snow",
]


def log(msg: str) -> None:
    print(msg, file=sys.stderr, flush=True)


class RateLimited(Exception):
    pass


@dataclass
class Candidate:
    """제공처와 상관없이 다루는 영상 후보."""
    id: str            # 예: "pixabay-12345"
    width: int         # 원본 가로
    height: int        # 원본 세로
    duration: float    # 제공처가 알려준 길이(초, 정수일 수 있음)
    file_url: str      # 받을 mp4 (세로 렌디션)
    file_width: int
    page_url: str
    author: str | None
    author_url: str | None
    tags: str = ""     # 태그 필터용 (Pixabay는 태그, Pexels는 페이지 URL)


# ---------------------------------------------------------------- HTTP + 캐시

def get_json(url: str, headers: dict, cache_dir: Path) -> tuple[dict, int | None]:
    """GET 후 JSON. 같은 URL은 24시간 동안 캐시에서 읽는다. (응답, 남은 요청 수)"""
    # 캐시 파일 이름에는 키가 들어가지 않도록 key 파라미터를 빼고 해시한다.
    parsed = urllib.parse.urlsplit(url)
    query = [(k, v) for k, v in urllib.parse.parse_qsl(parsed.query) if k != "key"]
    cache_key = hashlib.sha256(
        (parsed.netloc + parsed.path + "?" + urllib.parse.urlencode(query)).encode()
    ).hexdigest()[:24]
    cache_file = cache_dir / f"{cache_key}.json"
    if cache_file.exists() and time.time() - cache_file.stat().st_mtime < CACHE_TTL:
        return json.loads(cache_file.read_text(encoding="utf-8")), None

    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT, **headers})
    try:
        with urllib.request.urlopen(req, timeout=30) as res:
            data = json.load(res)
            remaining = res.headers.get("X-Ratelimit-Remaining") or res.headers.get("X-RateLimit-Remaining")
    except urllib.error.HTTPError as e:
        if e.code == 429:
            raise RateLimited() from e
        if e.code in (400, 401, 403):
            body = e.read().decode(errors="replace")[:200]
            sys.exit(f"API가 요청을 거부했습니다 ({e.code}): {body}\nAPI 키를 확인하세요.")
        raise
    cache_dir.mkdir(parents=True, exist_ok=True)
    cache_file.write_text(json.dumps(data), encoding="utf-8")
    return data, int(remaining) if remaining and remaining.isdigit() else None


# ---------------------------------------------------------------- 제공처

def pick_vertical(renditions: list[tuple[str, int, int]], min_width: int) -> tuple[str, int] | None:
    """(url, w, h) 중 세로이면서 min_width 이상에서 가장 작은 것. 없으면 가장 큰 세로."""
    vertical = [r for r in renditions if r[0] and r[1] > 0 and r[2] > r[1]]
    if not vertical:
        return None
    big_enough = [r for r in vertical if r[1] >= min_width]
    url, w, _ = min(big_enough, key=lambda r: r[1]) if big_enough else max(vertical, key=lambda r: r[1])
    return url, w


class Pixabay:
    name = "pixabay"
    env = "PIXABAY_API_KEY"
    per_page = 200
    max_results = 500  # 쿼리당 최대 totalHits
    attribution = "Pixabay (https://pixabay.com)"
    request_gap = 1.0  # 100회/60초 한도보다 넉넉히

    def __init__(self, key: str, cache_dir: Path):
        self.key, self.cache_dir = key, cache_dir

    def search(self, query: str, page: int, min_width: int) -> tuple[list[Candidate], bool, int | None]:
        params = urllib.parse.urlencode({
            "key": self.key, "q": query, "video_type": "film", "safesearch": "true",
            "per_page": self.per_page, "page": page,
        })
        data, remaining = get_json(f"https://pixabay.com/api/videos/?{params}", {}, self.cache_dir)
        hits = data.get("hits", [])
        out = []
        for h in hits:
            vids = h.get("videos") or {}
            rends = [(v.get("url", ""), v.get("width") or 0, v.get("height") or 0)
                     for v in (vids.get(k) or {} for k in ("tiny", "small", "medium", "large"))]
            chosen = pick_vertical(rends, min_width)
            if not chosen:
                continue
            biggest = max((r for r in rends if r[0]), key=lambda r: r[1] * r[2])
            out.append(Candidate(
                id=f"pixabay-{h['id']}", width=biggest[1], height=biggest[2],
                duration=float(h.get("duration") or 0), file_url=chosen[0], file_width=chosen[1],
                page_url=h.get("pageURL", ""), author=h.get("user"),
                author_url=f"https://pixabay.com/users/{h.get('user')}-{h.get('user_id')}/" if h.get("user") else None,
                tags=h.get("tags", ""),
            ))
        has_more = len(hits) == self.per_page and page * self.per_page < min(data.get("totalHits", 0), self.max_results)
        return out, has_more, remaining


class Pexels:
    name = "pexels"
    env = "PEXELS_API_KEY"
    per_page = 80
    attribution = "Pexels (https://www.pexels.com)"
    request_gap = 0.5

    def __init__(self, key: str, cache_dir: Path):
        self.key, self.cache_dir = key, cache_dir

    def search(self, query: str, page: int, min_width: int) -> tuple[list[Candidate], bool, int | None]:
        params = urllib.parse.urlencode({
            "query": query, "orientation": "portrait", "per_page": self.per_page, "page": page,
        })
        data, remaining = get_json(f"https://api.pexels.com/v1/videos/search?{params}",
                                   {"Authorization": self.key}, self.cache_dir)
        videos = data.get("videos", [])
        out = []
        for v in videos:
            rends = [(f.get("link", ""), f.get("width") or 0, f.get("height") or 0)
                     for f in v.get("video_files", []) if f.get("file_type") == "video/mp4"]
            chosen = pick_vertical(rends, min_width)
            if not chosen:
                continue
            user = v.get("user") or {}
            out.append(Candidate(
                id=f"pexels-{v['id']}", width=v.get("width") or 0, height=v.get("height") or 0,
                duration=float(v.get("duration") or 0), file_url=chosen[0], file_width=chosen[1],
                page_url=v.get("url", ""), author=user.get("name"), author_url=user.get("url"),
                tags=v.get("url", ""),
            ))
        return out, len(videos) == self.per_page, remaining


PROVIDERS: dict[str, Callable] = {"pixabay": Pixabay, "pexels": Pexels}


# ---------------------------------------------------------------- 파일 처리

def download(url: str, dest: Path) -> None:
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=120) as res, dest.open("wb") as f:
        shutil.copyfileobj(res, f)


def probe_duration(path: Path) -> float:
    out = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration",
         "-of", "default=nw=1:nk=1", str(path)],
        check=True, capture_output=True, text=True,
    ).stdout.strip()
    return float(out)


def transcode(src: Path, dest: Path, seconds: float, width: int, height: int, mute: bool) -> None:
    """앞 seconds초를 width x height로 채워 자른다(crop). 원본에 소리가 있으면 AAC로 남긴다."""
    vf = (
        f"scale={width}:{height}:force_original_aspect_ratio=increase,"
        f"crop={width}:{height},fps=30,setsar=1"
    )
    audio = ["-an"] if mute else ["-map", "0:a:0?", "-c:a", "aac", "-b:a", "128k", "-ac", "2"]
    subprocess.run(
        ["ffmpeg", "-nostdin", "-v", "error", "-y",
         "-i", str(src), "-t", f"{seconds}", "-map", "0:v:0", *audio, "-vf", vf,
         "-c:v", "libx264", "-preset", "medium", "-crf", "26",
         "-profile:v", "high", "-pix_fmt", "yuv420p",
         "-movflags", "+faststart", str(dest)],
        check=True,
    )


def has_audio(path: Path) -> bool:
    out = subprocess.run(
        ["ffprobe", "-v", "error", "-select_streams", "a", "-show_entries", "stream=index",
         "-of", "csv=p=0", str(path)],
        check=True, capture_output=True, text=True,
    ).stdout.strip()
    return bool(out)


def make_poster(src: Path, dest: Path) -> None:
    subprocess.run(
        ["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", str(src),
         "-frames:v", "1", "-q:v", "4", str(dest)],
        check=True,
    )


def process(c: Candidate, raw_dir: Path, videos_dir: Path, posters_dir: Path,
            seconds: float, width: int, height: int, mute: bool) -> tuple[Path, Path, float, bool]:
    raw = raw_dir / f"{c.id}.mp4"
    out_video = videos_dir / f"{c.id}.mp4"
    out_poster = posters_dir / f"{c.id}.jpg"
    try:
        download(c.file_url, raw)
        transcode(raw, out_video, seconds, width, height, mute)
        make_poster(out_video, out_poster)
        return out_video, out_poster, round(probe_duration(out_video), 2), has_audio(out_video)
    except BaseException:
        out_video.unlink(missing_ok=True)
        out_poster.unlink(missing_ok=True)
        raise
    finally:
        raw.unlink(missing_ok=True)


# ---------------------------------------------------------------- 매니페스트

def load_manifest(path: Path) -> dict:
    if path.exists():
        return json.loads(path.read_text(encoding="utf-8"))
    return {"videos": []}


def save_manifest(path: Path, manifest: dict) -> None:
    tmp = path.with_suffix(".json.tmp")
    tmp.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    tmp.replace(path)


# ---------------------------------------------------------------- 실행

def parse_args() -> argparse.Namespace:
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--provider", choices=PROVIDERS, default="pixabay")
    p.add_argument("--target", type=int, default=100, help="모을 영상 수 (기본 100)")
    p.add_argument("--out", type=Path, default=Path(__file__).parent / "output",
                   help="출력 폴더 (기본 tools/sample-shorts/output, git 무시됨)")
    p.add_argument("--queries", nargs="+", default=DEFAULT_QUERIES, help="검색 키워드들")
    p.add_argument("--max-pages", type=int, default=3, help="키워드당 최대 페이지 수")
    p.add_argument("--seconds", type=float, default=5.0, help="자를 길이(초), 기본 5")
    p.add_argument("--min-seconds", type=float, default=3.0, help="이보다 짧은 원본은 버림")
    p.add_argument("--width", type=int, default=720)
    p.add_argument("--height", type=int, default=1280)
    p.add_argument("--min-ratio", type=float, default=1.7,
                   help="세로/가로 최소 비율. 9:16은 1.78 (기본 1.7)")
    p.add_argument("--require-tag", default=None,
                   help="태그가 이 정규식(대소문자 무시)에 맞는 영상만 받음. 예: 'korea|seoul|busan'")
    p.add_argument("--mute", action="store_true", help="소리를 빼고 영상만 남김")
    p.add_argument("--download-gap", type=float, default=1.0, help="영상 하나 받은 뒤 쉬는 시간(초)")
    p.add_argument("--dry-run", action="store_true", help="검색만 하고 조건에 맞는 후보 수만 센다")
    return p.parse_args()


def candidates(provider, queries: list[str], max_pages: int, min_width: int,
               stats: dict) -> Iterator[tuple[str, Candidate]]:
    for query in queries:
        for page in range(1, max_pages + 1):
            found, has_more, remaining = provider.search(query, page, min_width)
            stats["requests"] += 1
            log(f"[{query} p{page}] 세로 렌디션 있는 후보 {len(found)}개"
                + (f" (남은 요청 {remaining})" if remaining is not None else " (캐시)"))
            for c in found:
                yield query, c
            if not has_more:
                break
            if remaining is not None and remaining < 3:
                raise RateLimited()
            time.sleep(provider.request_gap)


def main() -> None:
    args = parse_args()
    provider_cls = PROVIDERS[args.provider]
    api_key = os.environ.get(provider_cls.env, "").strip()
    if not api_key:
        sys.exit(f"{provider_cls.env} 환경변수가 없습니다.")
    if not args.dry_run:
        for tool in ("ffmpeg", "ffprobe"):
            if not shutil.which(tool):
                sys.exit(f"{tool}이 설치되어 있지 않습니다.")

    videos_dir, posters_dir = args.out / "videos", args.out / "posters"
    videos_dir.mkdir(parents=True, exist_ok=True)
    posters_dir.mkdir(parents=True, exist_ok=True)
    provider = provider_cls(api_key, args.out / ".cache")
    manifest_path = args.out / "manifest.json"
    manifest = load_manifest(manifest_path)
    seen = {v["id"] for v in manifest["videos"]}
    log(f"[{provider.name}] 이미 {len(seen)}개 있음. 목표 {args.target}개.")

    tag_re = re.compile(args.require_tag, re.I) if args.require_tag else None
    stats = {"requests": 0, "skipped_ratio": 0, "skipped_short": 0, "skipped_tag": 0,
             "failed": 0, "matched": 0}

    def have() -> int:
        return len(manifest["videos"]) + (stats["matched"] if args.dry_run else 0)

    try:
        with tempfile.TemporaryDirectory(prefix="shorts-raw-") as raw_dir:
            for query, c in candidates(provider, args.queries, args.max_pages, args.width, stats):
                if have() >= args.target:
                    break
                if c.id in seen:
                    continue
                if tag_re and not tag_re.search(c.tags):
                    stats["skipped_tag"] += 1
                    continue  # 다른 키워드에서 다시 볼 수 있게 seen에 넣지 않음
                seen.add(c.id)
                if c.width <= 0 or c.height / c.width < args.min_ratio:
                    stats["skipped_ratio"] += 1
                    continue
                if c.duration < args.min_seconds:
                    stats["skipped_short"] += 1
                    continue
                if args.dry_run:
                    stats["matched"] += 1
                    continue
                try:
                    video, poster, duration, audio = process(c, Path(raw_dir), videos_dir, posters_dir,
                                                             args.seconds, args.width, args.height,
                                                             args.mute)
                except (urllib.error.URLError, subprocess.CalledProcessError, ValueError, OSError) as e:
                    stats["failed"] += 1
                    log(f"  실패 {c.id}: {e}")
                    continue
                manifest["videos"].append({
                    "id": c.id,
                    "file": f"videos/{video.name}",
                    "poster": f"posters/{poster.name}",
                    "duration": duration,
                    "width": args.width,
                    "height": args.height,
                    "has_audio": audio,
                    "query": query,
                    "tags": c.tags,
                    "source": provider.attribution,
                    "source_url": c.page_url,
                    "author": c.author,
                    "author_url": c.author_url,
                })
                save_manifest(manifest_path, manifest)
                log(f"  + {len(manifest['videos'])}/{args.target} {video.name} ({duration}s)")
                time.sleep(args.download_gap)
    except RateLimited:
        log("요청 한도에 걸렸습니다. 잠시 뒤 같은 명령으로 이어서 돌리세요.")
    except KeyboardInterrupt:
        log("중단했습니다. 같은 명령으로 이어서 돌릴 수 있습니다.")

    if args.dry_run:
        log(f"[dry-run] 조건에 맞는 새 후보 {stats['matched']}개 (목표에 닿으면 세기를 멈춤)")
    else:
        save_manifest(manifest_path, manifest)
        log(f"완료: {len(manifest['videos'])}개 → {manifest_path}")
    log(f"통계: {stats}")


if __name__ == "__main__":
    main()
