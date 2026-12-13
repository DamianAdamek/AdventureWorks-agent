from google.adk.agents import Agent
from google.adk.tools.toolbox_toolset import ToolboxToolset

from .config import get_settings

settings = get_settings()

root_agent = Agent(
    name="sales_analyst",
    model=settings.model,
    description="Answers questions about AdventureWorks sales.",
    instruction="""
                Answer only from tool results, and never guess numbers.
                Amounts are in USD.
                2022 and 2025 are partial years, so say so whenever you compare them.
                For a year-over-year comparison, call the tool once per year.
                Ask a follow-up question when the category or year is unclear.
                Answer in the user's language.
                """,
    tools=[
        ToolboxToolset(server_url=settings.toolbox_url, toolset_name=settings.toolset)
    ],
)
