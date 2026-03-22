import json
import asyncio
import csv
import re
from parsel import Selector
from httpx import AsyncClient

HEADERS = {
    "Accept-Language": "en-US,en;q=0.9",
    "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.1 Safari/605.1.15",
    "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8",
}


def parse_top_movies(html: str) -> list[dict]:
    """Parse IMDB Top 250 page - extract from embedded JSON for complete data."""
    sel = Selector(text=html)
    movies = []
    
    # IMDB embeds full data as JSON in a script tag (all 250 movies)
    script = sel.xpath('//script[@type="application/ld+json"]/text()').get()
    if script:
        try:
            data = json.loads(script)
            items = data.get("itemListElement", [])
            for item in items:
                movie = item.get("item", {})
                movies.append({
                    "rank": item.get("position", ""),
                    "title": movie.get("name", ""),
                    "url": movie.get("url", ""),
                    "description": movie.get("description", ""),
                    "image": movie.get("image", ""),
                    "score": movie.get("aggregateRating", {}).get("ratingValue", ""),
                    "rating_count": movie.get("aggregateRating", {}).get("ratingCount", ""),
                    "genre": ", ".join(movie.get("genre", [])) if isinstance(movie.get("genre"), list) else movie.get("genre", ""),
                    "duration": movie.get("duration", "").replace("PT", "").replace("H", "h ").replace("M", "m"),
                    "content_rating": movie.get("contentRating", ""),
                })
            return movies
        except json.JSONDecodeError:
            pass
    
    # Fallback to HTML parsing if JSON not available
    for item in sel.css("li.ipc-metadata-list-summary-item"):
        title = item.css("h3.ipc-title__text::text").get()
        if title:
            title = title.split(". ", 1)[-1] if ". " in title else title
        
        metadata = item.css("span.cli-title-metadata-item::text").getall()
        score = item.css("span.ipc-rating-star--rating::text").get() or ""
        
        movies.append({
            "title": title or "",
            "year": metadata[0] if len(metadata) > 0 else "",
            "duration": metadata[1] if len(metadata) > 1 else "",
            "content_rating": metadata[2] if len(metadata) > 2 else "",
            "score": score,
        })
    
    return movies


async def scrape_imdb_top(url: str) -> list[dict]:
    """Scrape the IMDB Top 250 page."""
    async with AsyncClient(headers=HEADERS, follow_redirects=True) as client:
        print(f"Scraping {url}...")
        resp = await client.get(url, timeout=15.0)
        resp.raise_for_status()
        print(f"Status: {resp.status_code}")
        return parse_top_movies(resp.text)


def write_to_csv(movies: list[dict], filename: str):
    """Write movies to CSV file."""
    if not movies:
        print("No movies to write.")
        return
    
    headers = movies[0].keys()
    with open(filename, mode='w', newline='', encoding='utf-8') as f:
        writer = csv.DictWriter(f, fieldnames=headers)
        writer.writeheader()
        writer.writerows(movies)
    print(f"Saved {len(movies)} movies to {filename}")


if __name__ == "__main__":
    url = "https://www.imdb.com/chart/top/"
    movies = asyncio.run(scrape_imdb_top(url))
    
    print(json.dumps(movies[:5], indent=2))  # Preview first 5
    print(f"\nTotal movies found: {len(movies)}")
    
    write_to_csv(movies, "imdb_top_250.csv")

    