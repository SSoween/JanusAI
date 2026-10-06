"""
title: Kiwix Survivor Library
author: local
version: 0.2
required_open_webui_version: 0.3.0
description: Search the offline Survivor Library (233 GB of vintage technical books) via Kiwix.
"""

import requests
from pydantic import BaseModel, Field


class Tools:
    class Valves(BaseModel):
        KIWIX_URL: str = Field(
            default="http://kiwix-serve:8080",
            description="Base URL of the Kiwix server",
        )
        BOOK_NAME: str = Field(
            default="survivorlibrary.com_en_all_2025-09",
            description="Name of the ZIM book (without .zim extension)",
        )
        MAX_RESULTS: int = Field(
            default=5,
            description="Maximum number of search results",
        )

    def __init__(self):
        self.valves = self.Valves()

    def search_kiwix(self, query: str) -> str:
        """
        Search the offline Survivor Library for a query.
        Use this when the user asks about vintage technical topics:
        blacksmithing, steam engines, agriculture, machining, woodworking,
        electricity, chemistry, gunsmithing, etc.

        :param query: The search query (e.g. "steam engine" or "blacksmith forge")
        :return: Search results (titles, snippets, links)
        """
        base = self.valves.KIWIX_URL
        book = self.valves.BOOK_NAME

        # Kiwix search endpoint
        url = f"{base}/search"
        params = {
            "books.name": book,
            "pattern": query,
            "pageLength": self.valves.MAX_RESULTS,
        }
        try:
            r = requests.get(url, params=params, timeout=20)
            r.raise_for_status()
            return r.text
        except Exception as e:
            return f"Error contacting Kiwix: {e}"
