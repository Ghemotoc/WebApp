"""MediaWiki API access for the Arabic and Persian Wikisource jobs (Job 2, 1 Dec 2026).

What it does: one polite API helper for ar.wikisource.org and fa.wikisource.org. It reuses the first
download's batch renderer (../eu-download/tools/wsapi_eu.py: parse_batch renders ten pages per call)
but swaps in this module's api(), which waits at least 2 seconds before every request (Robert's
rule for this job; the first download waited 1.2 s), sends a descriptive User-Agent with a contact
address (Wikimedia's User-Agent policy) and asks for maxlag=5 so the wiki can slow us down.
On 429, 5xx or maxlag it backs off and tries again later; it never tries to get round a block.

Who calls it: tools/search_ws.py and tools/fetch_ws.py.
What it calls next: the Wikisource API only.
"""
import json
import os
import ssl
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

EU_TOOLS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "eu-download", "tools")
sys.path.insert(0, os.path.abspath(EU_TOOLS))
import wsapi_eu  # noqa: E402  (the first download's renderer, reused)

USER_AGENT = "GhemotocBot/0.1 (https://ghemotoc.tech; hello@ghemotoc.tech) classics download"
CONTEXT = ssl.create_default_context(cafile=os.environ.get("SSL_CERT_FILE") or None)
PAUSE_SECONDS = 2.0  # Robert: at least 2 s between requests to any site
REQUEST_COUNT = [0]


def api(host, params):
    """POST one API call and return the decoded JSON.

    Inputs: the wiki host ("ar.wikisource.org") and the API parameters.
    Backs off on HTTP 429 and 5xx (Retry-After plus a growing wait) and on maxlag.
    Raises RuntimeError after many failed tries, so a long outage stops the run instead of looping.
    """
    body = urllib.parse.urlencode(dict(params, format="json", formatversion="2", maxlag="5")).encode()
    for attempt in range(40):
        # Step 1: the pause before every request, retries included.
        time.sleep(PAUSE_SECONDS)
        REQUEST_COUNT[0] += 1
        try:
            request = urllib.request.Request(f"https://{host}/w/api.php", data=body,
                                             headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(request, timeout=180, context=CONTEXT) as response:
                data = json.loads(response.read().decode("utf-8"))
            # Step 2: the wiki's replicas are behind; wait longer each time.
            if data.get("error", {}).get("code") == "maxlag":
                time.sleep(10 + 10 * attempt)
                continue
            return data
        except urllib.error.HTTPError as error:
            # Step 3: slowed down or a server error: wait (at least 30 s on 429) and try again.
            if error.code in (429, 500, 502, 503, 504):
                retry_after = int(error.headers.get("retry-after") or 0)
                wait = min(600, max(30 if error.code == 429 else 10, retry_after) + 15 * attempt)
                print(f"  HTTP {error.code}, waiting {wait}s", file=sys.stderr, flush=True)
                time.sleep(wait)
                continue
            raise
        except (urllib.error.URLError, TimeoutError, ConnectionError) as error:
            print(f"  network error {error}, waiting", file=sys.stderr, flush=True)
            time.sleep(15 * (attempt + 1))
    raise RuntimeError(f"gave up on {host} after 40 tries")


# The first download's renderer calls its own module-level api(); point it at this one.
wsapi_eu.api = api
parse_page = wsapi_eu.parse_page
parse_batch = wsapi_eu.parse_batch


def query_all(host, params, key):
    """Run a list query through all its continuation pages; returns the joined list under `key`."""
    items, params = [], dict(params, action="query")
    while True:
        data = api(host, params)
        items += data.get("query", {}).get(key, [])
        if "continue" not in data:
            return items
        params = dict(params, **data["continue"])
