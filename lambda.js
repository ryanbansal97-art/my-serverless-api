exports.handler = async (event) => {
    const response = {
        statusCode: 200,
        headers: {
            "Content-Type": "application/json",
        },
        body: JSON.stringify({
            message: "Hello from your Automated Terraform API! 🚀",
            path: event.rawPath
        }),
    };
    return response;
};
