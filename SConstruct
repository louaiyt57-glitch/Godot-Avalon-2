#!/usr/bin/env python
import os

env = SConscript("./godot-cpp/SConstruct")
env.Append(CPPPATH=["cpp/src/"])
sources = Glob("cpp/src/*.cpp")

if env["platform"] == "macos":
    library = env.SharedLibrary(
        "cpp/project/bin/libavalon.{}.{}.framework/libavalon.{}.{}".format(
            env["platform"], env["target"], env["platform"], env["target"]
        ),
        source=sources,
    )
elif env["platform"] == "android":
    library = env.SharedLibrary(
        "cpp/project/bin/libavalon.{}.{}.so".format(env["platform"], env["target"]),
        source=sources,
    )
else:
    library = env.SharedLibrary(
        "cpp/project/bin/libavalon.{}.{}.so".format(env["platform"], env["target"]),
        source=sources,
    )

Default(library)
