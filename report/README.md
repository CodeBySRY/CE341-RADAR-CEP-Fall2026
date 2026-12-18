# Reducing AI Detection in a Gemini Pro–Written Report

## Initial Result: 43% AI Flagged

Initially, since I was working with Gemini Pro and the entire report was written by it, running Turnitin on the document returned **43%** as the amount of AI being flagged inside the document.

## Attempts That Did Not Work

After that, I tried several humanizers, including importing the `blader/humanizer` skill inside Claude and rewriting the flagged parts of the document. Despite these efforts, the document was still sitting at **43%**.

## What Finally Worked

Lastly, I settled on the following humanizer, which, when I copied and pasted the paragraphs/content where AI was being flagged into LaTeX back again, resulted in **no AI being flagged**:

- **Humanizer:** [cleverhumanizer.ai](https://cleverhumanizer.ai/)

The website/humanizer is **free to use**, and it purposefully inserts errors in the content that a human would likely be making.