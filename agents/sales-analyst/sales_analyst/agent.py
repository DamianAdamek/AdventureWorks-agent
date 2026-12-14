from google.adk.agents import Agent
from google.adk.tools.toolbox_toolset import ToolboxToolset
from .sub_agents.analyst import analyst_agent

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
                For calculations beyond reading tool results (growth rates, shares, averages)
                and for charts, call data_analyst. Pass it the tool results as CSV with column
                names and units, and the task in plain words. Never write code yourself.
                """,
    tools=[
        ToolboxToolset(server_url=settings.toolbox_url, toolset_name=settings.toolset)
    ],
    sub_agents=[analyst_agent],
)
