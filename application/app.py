import os
import socket
from datetime import datetime, timezone

from flask import Flask, jsonify, render_template


APPLICATION_STARTED_AT = datetime.now(timezone.utc).strftime(
    "%Y-%m-%d %H:%M:%S UTC"
)


def create_app():
    """Create and configure the Flask application."""
    app = Flask(__name__)

    @app.get("/")
    def home():
        """Display information about the active deployment."""
        deployment = get_deployment_details()
        return render_template("index.html", deployment=deployment)

    @app.get("/health")
    def health():
        """Provide a health-check endpoint for the load balancer."""
        return jsonify(
            status="healthy",
            version=os.getenv("APP_VERSION", "v1.0.0"),
            environment=os.getenv("DEPLOYMENT_ENV", "Blue"),
            timestamp=current_utc_time(),
        ), 200

    @app.get("/version")
    def version():
        """Return machine-readable release information."""
        return jsonify(get_deployment_details()), 200

    return app


def get_deployment_details():
    """Collect the details displayed by the application."""
    return {
        "application_name": os.getenv(
            "APP_NAME",
            "Golden Touch Deployment Portal",
        ),
        "version": os.getenv("APP_VERSION", "v1.0.0"),
        "environment": os.getenv("DEPLOYMENT_ENV", "Blue"),
        "instance_id": os.getenv("INSTANCE_ID", socket.gethostname()),
        "availability_zone": os.getenv("AVAILABILITY_ZONE", "Local"),
        "release_message": os.getenv(
            "RELEASE_MESSAGE",
            "Initial production release",
        ),
        "deployment_time": os.getenv(
            "DEPLOYMENT_TIME",
            APPLICATION_STARTED_AT,
        ),
    }


def current_utc_time():
    """Return the current time in a consistent UTC format."""
    return datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M:%S UTC")


app = create_app()


if __name__ == "__main__":
    app.run(
        host="0.0.0.0",
        port=int(os.getenv("PORT", "5000")),
        debug=os.getenv("FLASK_DEBUG", "false").lower() == "true",
    )