
import streamlit as st
import pandas as pd
from pathlib import Path

st.set_page_config(page_title="Zippto Night Owl", layout="wide")
st.title("Zippto Night Owl Dashboard")

df = pd.read_csv(Path(__file__).parent / "city_metrics.csv")

cities = st.sidebar.multiselect(
    "Select cities",
    options=df["city"].tolist(),
    default=df["city"].tolist()
)

filtered = df[df["city"].isin(cities)]

if filtered.empty:
    st.info("Select at least one city.")
    st.stop()

st.metric("Net GMV", f"₹{filtered['net_gmv'].sum():,.2f}")

st.subheader("Net GMV by city")
st.bar_chart(filtered.set_index("city")["net_gmv"])

st.subheader("Night contribution margin per order")
st.bar_chart(filtered.set_index("city")["margin_per_night_order"])

st.subheader("City metrics")
st.dataframe(filtered, use_container_width=True)
