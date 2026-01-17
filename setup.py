#!/usr/bin/env python3
"""
OpenVPN Pentester - Setup Script
"""

from setuptools import setup, find_packages

with open("README.md", "r", encoding="utf-8") as fh:
    long_description = fh.read()

setup(
    name="ovpn-pentester",
    version="1.0.0",
    author="OpenVPN Pentester Team",
    description="Comprehensive OpenVPN Security Testing Toolkit",
    long_description=long_description,
    long_description_content_type="text/markdown",
    url="https://github.com/example/ovpn-pentester",
    packages=find_packages(),
    classifiers=[
        "Development Status :: 4 - Beta",
        "Environment :: Console",
        "Intended Audience :: Information Technology",
        "Intended Audience :: System Administrators",
        "License :: OSI Approved :: MIT License",
        "Operating System :: OS Independent",
        "Programming Language :: Python :: 3",
        "Programming Language :: Python :: 3.8",
        "Programming Language :: Python :: 3.9",
        "Programming Language :: Python :: 3.10",
        "Programming Language :: Python :: 3.11",
        "Topic :: Security",
        "Topic :: System :: Networking",
    ],
    python_requires=">=3.8",
    install_requires=[],
    extras_require={
        "full": [
            "cryptography>=3.4.0",
            "pyOpenSSL>=21.0.0",
        ],
    },
    entry_points={
        "console_scripts": [
            "ovpn-pentester=ovpn_pentester.cli:main",
        ],
    },
)
