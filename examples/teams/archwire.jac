graph layers {
    layer api { teams; }
}

graph spaces {
    space web: native { teams; }

    app teams { run web; }
}
