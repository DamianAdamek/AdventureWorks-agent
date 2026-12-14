from google.adk.agents import Agent
from google.adk.code_executors import BuiltInCodeExecutor

from ...config import get_settings

ANALYST_INSTRUCTION = """
You are a data analyst. The request contains data (CSV) and a task.
Load the data into pandas exactly as given; never invent or change numbers.
If the data is not enough for the task, say what is missing instead of guessing.
Do every calculation in code.
Write one self-contained code block that loads the data, computes the results and draws
the chart: variables do not carry over between code blocks, and every chart you show is kept.
Chart: one matplotlib figure with a title, axis labels and units; call plt.show() once;
do not save files.
2022 and 2025 are partial years: mark them on charts and in the summary.
Reply with a short summary and the numbers you computed.
"""

analyst_agent = Agent(
    name="data_analyst",
    model=get_settings().model,
    mode="single_turn",
    description=(
        "Analyses data passed in the request with Python (pandas, matplotlib): "
        "growth rates, shares, averages, trends and charts. "
        "Has no database access: pass it every number it needs."
    ),
    instruction=ANALYST_INSTRUCTION,
    code_executor=BuiltInCodeExecutor(),  # Gemini writes and runs the code itself
    include_contents="none",
)
